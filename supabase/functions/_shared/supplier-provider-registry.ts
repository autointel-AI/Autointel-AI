import {
  createDisabledSupplierAdapter,
  ProviderNotEnabledError,
  type SupplierConnectionContext,
  type SupplierPartQuery,
  type SupplierProviderAdapter,
  type SupplierProviderKey,
  type SupplierQuote,
} from "./supplier-provider-adapter.ts";

export const SUPPLIER_PROVIDERS: readonly SupplierProviderKey[] = [
  "repairlink",
  "partstech",
  "nexpart",
] as const;

export type ProviderSearchOutcome = {
  provider: SupplierProviderKey;
  status: "connected" | "not_connected" | "not_entitled" | "error";
  results: SupplierQuote[];
  message?: string;
};

export type SupplierOrderApproval = {
  organizationId: string;
  userId: string;
  branchId?: string;
  provider: SupplierProviderKey;
  draftReference: string;
  approvalId: string;
  idempotencyKey: string;
};

export type SupplierOrderApprovalVerifier = (
  approval: SupplierOrderApproval,
) => Promise<boolean>;

export type UnifiedSupplierSearchResult = {
  results: SupplierQuote[];
  providers: ProviderSearchOutcome[];
};

/**
 * Server-side registry. The default registry is deliberately disabled.
 * A provider may only be injected after its contract, credentials, entitlement,
 * sandbox, and security gates have been approved by the application operator.
 */
export class SupplierProviderRegistry {
  private readonly adapters: Map<SupplierProviderKey, SupplierProviderAdapter>;

  constructor(
    adapters: SupplierProviderAdapter[] = [],
    private readonly verifyOrderApproval: SupplierOrderApprovalVerifier = async () => false,
  ) {
    this.adapters = new Map(
      SUPPLIER_PROVIDERS.map((provider) => [
        provider,
        createDisabledSupplierAdapter(provider),
      ]),
    );
    for (const adapter of adapters) {
      if (!SUPPLIER_PROVIDERS.includes(adapter.provider)) {
        throw new Error("Unsupported supplier provider.");
      }
      this.adapters.set(adapter.provider, adapter);
    }
  }

  getAdapter(provider: SupplierProviderKey): SupplierProviderAdapter {
    const adapter = this.adapters.get(provider);
    if (!adapter) throw new Error("Unsupported supplier provider.");
    return adapter;
  }

  async search(
    context: SupplierConnectionContext,
    query: SupplierPartQuery,
    providers: SupplierProviderKey[] = [...SUPPLIER_PROVIDERS],
  ): Promise<UnifiedSupplierSearchResult> {
    assertConnectionContext(context);
    assertSearchQuery(query);
    if (query.branchId !== undefined && query.branchId !== context.branchId) {
      throw new Error("Requested branch does not match the authenticated branch context.");
    }
    const scopedQuery = { ...query, branchId: context.branchId };

    const uniqueProviders = [...new Set(providers)];
    const outcomes = await Promise.all(
      uniqueProviders.map(async (provider): Promise<ProviderSearchOutcome> => {
        if (!context.providerEntitlements.includes(provider)) {
          return {
            provider,
            status: "not_entitled",
            results: [],
            message: "This workspace is not entitled to this provider.",
          };
        }

        try {
          const adapter = this.getAdapter(provider);
          const connection = await adapter.getConnectionStatus(context);
          if (!connection.connected) {
            return {
              provider,
              status: "not_connected",
              results: [],
              message: "Provider connection is not active.",
            };
          }
          const quotes = await adapter.searchParts(context, scopedQuery);
          return {
            provider,
            status: "connected",
            results: quotes.map((quote) => validateProviderQuote(provider, quote)),
          };
        } catch (error) {
          return {
            provider,
            status: "error",
            results: [],
            // Do not expose provider response bodies, credentials, or stack traces.
            message: error instanceof ProviderNotEnabledError
              ? "Provider integration is not enabled."
              : "Provider search failed. Other supplier results remain available.",
          };
        }
      }),
    );

    return {
      results: outcomes.flatMap((outcome) => outcome.results),
      providers: outcomes,
    };
  }

  async submitOrder(
    provider: SupplierProviderKey,
    context: SupplierConnectionContext,
    draftReference: string,
    explicitApprovalId: string,
    idempotencyKey: string,
  ): Promise<{ externalOrderReference: string }> {
    assertConnectionContext(context);
    if (!context.providerEntitlements.includes(provider)) throw new Error("Provider entitlement is required.");
    if (!isNonEmptyString(draftReference) || !isNonEmptyString(explicitApprovalId)) {
      throw new Error("An approved draft and explicit approval are required.");
    }
    if (!/^[A-Za-z0-9._:-]{16,128}$/.test(idempotencyKey)) {
      throw new Error("A valid idempotency key is required.");
    }

    const approved = await this.verifyOrderApproval({
      organizationId: context.organizationId,
      userId: context.userId,
      branchId: context.branchId,
      provider,
      draftReference,
      approvalId: explicitApprovalId,
      idempotencyKey,
    });
    if (!approved) throw new Error("A verified, authorized order approval is required.");

    const adapter = this.getAdapter(provider);
    const connection = await adapter.getConnectionStatus(context);
    if (!connection.connected) {
      throw new Error("Provider connection is not active.");
    }
    return adapter.submitOrder(
      context,
      draftReference,
      explicitApprovalId,
      idempotencyKey,
    );
  }
}

export function createDefaultSupplierProviderRegistry(): SupplierProviderRegistry {
  return new SupplierProviderRegistry();
}

function assertConnectionContext(context: SupplierConnectionContext): void {
  if (!isNonEmptyString(context.organizationId) || !isNonEmptyString(context.userId)) {
    throw new Error("Authenticated organization and user context are required.");
  }
  if (context.branchId !== undefined && !isNonEmptyString(context.branchId)) {
    throw new Error("Branch context must be a non-empty identifier.");
  }
}

function assertSearchQuery(query: SupplierPartQuery): void {
  if (!isNonEmptyString(query.query)) {
    throw new Error("A parts search term is required.");
  }
  if (!Number.isInteger(query.quantity) || query.quantity < 1 || query.quantity > 10000) {
    throw new Error("Quantity must be a whole number between 1 and 10000.");
  }
  if (query.vehicle?.vin && !/^[A-HJ-NPR-Z0-9]{17}$/i.test(query.vehicle.vin)) {
    throw new Error("VIN must contain 17 valid characters.");
  }
}

function validateProviderQuote(
  expectedProvider: SupplierProviderKey,
  quote: SupplierQuote,
): SupplierQuote {
  if (quote.provider !== expectedProvider) {
    throw new Error("Provider response identity did not match the requested provider.");
  }
  if (
    !isNonEmptyString(quote.providerQuoteId) ||
    !isNonEmptyString(quote.supplierName) ||
    !isNonEmptyString(quote.partNumber) ||
    !isNonEmptyString(quote.description)
  ) {
    throw new Error("Provider response omitted required quote identity fields.");
  }
  const priceComponents = [
    quote.unitPrice,
    quote.coreCharge ?? 0,
    quote.fees ?? 0,
    quote.tax ?? 0,
  ];
  if (priceComponents.some((value) => !Number.isFinite(value) || value < 0)) {
    throw new Error("Provider response contained an invalid price component.");
  }
  if (!Number.isFinite(Date.parse(quote.checkedAt))) {
    throw new Error("Provider response contained an invalid quote timestamp.");
  }
  if (
    quote.availableQuantity !== undefined &&
    (!Number.isInteger(quote.availableQuantity) || quote.availableQuantity < 0)
  ) {
    throw new Error("Provider response contained an invalid available quantity.");
  }
  if (!["in_stock", "limited", "backorder", "unavailable", "unknown"].includes(quote.availability)) {
    throw new Error("Provider response contained an invalid availability status.");
  }
  if (!["verified", "unverified", "not_applicable"].includes(quote.fitmentStatus)) {
    throw new Error("Provider response contained an invalid fitment status.");
  }
  if (quote.fitmentStatus === "verified" && !isNonEmptyString(quote.fitmentEvidence)) {
    throw new Error("Verified fitment requires provider evidence.");
  }
  for (const timestamp of [quote.estimatedDeliveryAt, quote.expiresAt]) {
    if (timestamp !== undefined && !Number.isFinite(Date.parse(timestamp))) {
      throw new Error("Provider response contained an invalid optional timestamp.");
    }
  }
  return quote;
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}
