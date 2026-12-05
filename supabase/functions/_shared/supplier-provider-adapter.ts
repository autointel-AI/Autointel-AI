export type SupplierProviderKey = "repairlink" | "partstech" | "nexpart";

export type SupplierAvailability =
  | "in_stock"
  | "limited"
  | "backorder"
  | "unavailable"
  | "unknown";

export interface SupplierVehicleContext {
  vin?: string;
  year?: number;
  make?: string;
  model?: string;
  trim?: string;
  engine?: string;
}

export interface SupplierPartQuery {
  query: string;
  partNumber?: string;
  quantity: number;
  vehicle?: SupplierVehicleContext;
  branchId?: string;
}

export interface SupplierQuote {
  provider: SupplierProviderKey;
  providerQuoteId: string;
  supplierName: string;
  supplierLocation?: string;
  partNumber: string;
  brand?: string;
  description: string;
  fitmentStatus: "verified" | "unverified" | "not_applicable";
  fitmentEvidence?: string;
  unitPrice: number;
  coreCharge?: number;
  fees?: number;
  tax?: number;
  availability: SupplierAvailability;
  availableQuantity?: number;
  checkedAt: string;
  estimatedDeliveryAt?: string;
  returnPolicy?: string;
  expiresAt?: string;
}

export interface SupplierConnectionContext {
  organizationId: string;
  userId: string;
  branchId?: string;
  providerEntitlements: SupplierProviderKey[];
}

export interface SupplierProviderAdapter {
  readonly provider: SupplierProviderKey;
  getConnectionStatus(context: SupplierConnectionContext): Promise<{
    connected: boolean;
    reason?: string;
  }>;
  searchParts(
    context: SupplierConnectionContext,
    query: SupplierPartQuery,
  ): Promise<SupplierQuote[]>;
  checkAvailability(
    context: SupplierConnectionContext,
    quote: SupplierQuote,
    quantity: number,
  ): Promise<SupplierQuote>;
  createDraftCart(
    context: SupplierConnectionContext,
    quote: SupplierQuote,
    quantity: number,
  ): Promise<{ draftReference: string }>;
  submitOrder(
    context: SupplierConnectionContext,
    draftReference: string,
    explicitApprovalId: string,
    idempotencyKey: string,
  ): Promise<{ externalOrderReference: string }>;
}

/**
 * Safe default for providers without approved credentials, contract and sandbox.
 * It deliberately fails closed. Never replace with scraping or browser automation.
 */
export class ProviderNotEnabledError extends Error {
  constructor(provider: SupplierProviderKey) {
    super(`${provider} integration is not enabled for this AutoIntel workspace.`);
    this.name = "ProviderNotEnabledError";
  }
}

export function createDisabledSupplierAdapter(
  provider: SupplierProviderKey,
): SupplierProviderAdapter {
  const disabled = async (): Promise<never> => {
    throw new ProviderNotEnabledError(provider);
  };
  return {
    provider,
    getConnectionStatus: async () => ({
      connected: false,
      reason: "Partner approval, credentials and sandbox validation are required.",
    }),
    searchParts: disabled,
    checkAvailability: disabled,
    createDraftCart: disabled,
    submitOrder: disabled,
  };
}

export function calculateSupplierQuoteTotal(
  quote: SupplierQuote,
  quantity: number,
): number {
  if (!Number.isInteger(quantity) || quantity < 1) {
    throw new Error("Quantity must be a positive whole number.");
  }
  const values = [
    quote.unitPrice,
    quote.coreCharge ?? 0,
    quote.fees ?? 0,
    quote.tax ?? 0,
  ];
  if (values.some((value) => !Number.isFinite(value) || value < 0)) {
    throw new Error("Supplier quote contains an invalid price component.");
  }
  return quote.unitPrice * quantity +
    (quote.coreCharge ?? 0) * quantity +
    (quote.fees ?? 0) +
    (quote.tax ?? 0);
}
