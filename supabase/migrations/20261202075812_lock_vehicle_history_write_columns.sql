revoke update on public.vehicle_ownership_events from authenticated;
grant select,insert,delete on public.vehicle_ownership_events to authenticated;

revoke update on public.vehicle_recall_records from authenticated;
grant update (status,last_checked_at,verified_at,notes,updated_at) on public.vehicle_recall_records to authenticated;

revoke update on public.vehicle_service_reminders from authenticated;
grant update (reminder_type,description,due_date,due_mileage,status,completed_at,completed_by,updated_at) on public.vehicle_service_reminders to authenticated;

revoke update on public.vehicle_reports from authenticated;
grant update (report_type,provider_order_id,imported_at,source_url,report_notes,report_data,report_status,provider_reference) on public.vehicle_reports to authenticated;
