#!/usr/bin/env bash
set -euo pipefail

# Cloud Resource Manager - Development seed data (idempotent)
# Uses db_connection.txt as the authoritative connection reference.
#
# Users created:
# - admin@acme.com / password: "password" (bcrypt hash from common examples)
# - member@acme.com / password: "password" (same hash)
#
# IMPORTANT: This is development seed data only.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

if [[ ! -f "db_connection.txt" ]]; then
  echo "ERROR: db_connection.txt not found in $ROOT_DIR"
  exit 1
fi

CONN_URL="$(sed -E 's/^psql[[:space:]]+//' db_connection.txt | tr -d '\n')"
if [[ -z "$CONN_URL" ]]; then
  echo "ERROR: Could not parse connection URL from db_connection.txt"
  exit 1
fi

run_sql() {
  local sql="$1"
  psql "$CONN_URL" -v ON_ERROR_STOP=1 -c "$sql"
}

echo "Seeding Cloud Resource Manager data into: $CONN_URL"

# Stable IDs (helps predictable local demos and backend dev)
ADMIN_USER_ID="00000000-0000-0000-0000-000000000001"
MEMBER_USER_ID="00000000-0000-0000-0000-000000000002"
ORG_ID="00000000-0000-0000-0000-000000000100"

AWS_ACCOUNT_ID="00000000-0000-0000-0000-000000000300"
AZURE_ACCOUNT_ID="00000000-0000-0000-0000-000000000301"
GCP_ACCOUNT_ID="00000000-0000-0000-0000-000000000302"

AWS_CRED_ID="00000000-0000-0000-0000-000000000400"
AZURE_CRED_ID="00000000-0000-0000-0000-000000000401"
GCP_CRED_ID="00000000-0000-0000-0000-000000000402"

# bcrypt hash commonly used in examples (hash for plaintext "password")
BCRYPT_PASSWORD_HASH="\$2a\$10\$7EqJtq98hPqEX7fNZaFWoOhi5ZtM9kR0hpmf5V0e0pG5GvYk1o3yu"

# Users
run_sql "INSERT INTO users(id,email,username,password_hash,full_name,role,email_verified)
VALUES
  ('$ADMIN_USER_ID','admin@acme.com','admin','$BCRYPT_PASSWORD_HASH','Acme Admin','admin',true),
  ('$MEMBER_USER_ID','member@acme.com','member','$BCRYPT_PASSWORD_HASH','Acme Member','user',true)
ON CONFLICT (email) DO NOTHING;"

# Organization
run_sql "INSERT INTO organizations(id,name,slug,description,owner_id,settings)
VALUES
  ('$ORG_ID','Acme Corp','acme','Demo organization for development/testing.','$ADMIN_USER_ID',
   '{\"theme\":\"royal-purple\",\"defaultCurrency\":\"USD\"}'::jsonb)
ON CONFLICT (slug) DO NOTHING;"

# Memberships
run_sql "INSERT INTO user_organization_members(id,user_id,organization_id,role)
VALUES
  ('00000000-0000-0000-0000-000000000200','$ADMIN_USER_ID','$ORG_ID','admin'),
  ('00000000-0000-0000-0000-000000000201','$MEMBER_USER_ID','$ORG_ID','member')
ON CONFLICT (user_id, organization_id) DO NOTHING;"

# Cloud accounts
run_sql "INSERT INTO cloud_accounts(id,organization_id,provider,account_name,account_number,account_email,is_active,sync_frequency,last_sync_at,next_sync_at,sync_status)
VALUES
  ('$AWS_ACCOUNT_ID','$ORG_ID','aws','Acme AWS Prod','123456789012','aws-billing@acme.com',true,360,NOW() - interval '30 minutes',NOW() + interval '5 hours','success'),
  ('$AZURE_ACCOUNT_ID','$ORG_ID','azure','Acme Azure Sub','sub-11111111','azure-billing@acme.com',true,720,NOW() - interval '45 minutes',NOW() + interval '6 hours','success'),
  ('$GCP_ACCOUNT_ID','$ORG_ID','gcp','Acme GCP Project','proj-22222222','gcp-billing@acme.com',true,720,NOW() - interval '50 minutes',NOW() + interval '6 hours','success')
ON CONFLICT (organization_id, provider, account_number) DO NOTHING;"

# Cloud credentials (mock encrypted bytes)
run_sql "INSERT INTO cloud_credentials(id,cloud_account_id,provider_type,credential_type,encrypted_credential,is_valid,last_verified_at)
VALUES
  ('$AWS_CRED_ID','$AWS_ACCOUNT_ID','aws','access_key',decode('00112233445566778899aabbccddeeff','hex'),true,NOW()),
  ('$AZURE_CRED_ID','$AZURE_ACCOUNT_ID','azure','service_principal',decode('deadbeefcafe','hex'),true,NOW()),
  ('$GCP_CRED_ID','$GCP_ACCOUNT_ID','gcp','service_account',decode('cafebabef00d','hex'),true,NOW())
ON CONFLICT (id) DO NOTHING;"

# Resources (AWS/Azure/GCP)
run_sql "INSERT INTO resources(id,cloud_account_id,organization_id,resource_id,resource_name,resource_type,provider,region,state,resource_metadata,tags,cost_daily,cost_monthly,last_synced_at)
VALUES
  ('00000000-0000-0000-0000-000000000500','$AWS_ACCOUNT_ID','$ORG_ID','i-0abc123','web-server-1','EC2','aws','us-east-1','running',
   '{\"instance_type\":\"t3.medium\",\"vpc_id\":\"vpc-01\",\"subnet_id\":\"subnet-01\"}'::jsonb,
   '{\"Environment\":\"production\",\"Team\":\"engineering\"}'::jsonb,
   12.50,380.00,NOW()),
  ('00000000-0000-0000-0000-000000000501','$AWS_ACCOUNT_ID','$ORG_ID','db-0def456','postgres-db-1','RDS','aws','us-east-1','available',
   '{\"engine\":\"postgres\",\"engine_version\":\"14.7\",\"instance_class\":\"db.t3.medium\"}'::jsonb,
   '{\"Environment\":\"production\",\"Team\":\"data\"}'::jsonb,
   9.75,295.00,NOW()),
  ('00000000-0000-0000-0000-000000000510','$AZURE_ACCOUNT_ID','$ORG_ID','vm-az-001','api-vm-1','VM','azure','eastus','running',
   '{\"size\":\"Standard_D2s_v3\"}'::jsonb,
   '{\"Environment\":\"staging\",\"Team\":\"platform\"}'::jsonb,
   6.40,195.00,NOW()),
  ('00000000-0000-0000-0000-000000000511','$AZURE_ACCOUNT_ID','$ORG_ID','st-az-001','blob-storage-1','Storage','azure','eastus','active',
   '{\"kind\":\"StorageV2\"}'::jsonb,
   '{\"Environment\":\"production\",\"DataClass\":\"public\"}'::jsonb,
   2.10,64.00,NOW()),
  ('00000000-0000-0000-0000-000000000520','$GCP_ACCOUNT_ID','$ORG_ID','gce-001','worker-1','ComputeEngine','gcp','us-central1','running',
   '{\"machine_type\":\"e2-medium\"}'::jsonb,
   '{\"Environment\":\"development\",\"Team\":\"engineering\"}'::jsonb,
   3.25,98.00,NOW()),
  ('00000000-0000-0000-0000-000000000521','$GCP_ACCOUNT_ID','$ORG_ID','gcs-001','assets-bucket','CloudStorage','gcp','us-central1','active',
   '{\"storage_class\":\"STANDARD\"}'::jsonb,
   '{\"Environment\":\"production\",\"Team\":\"marketing\"}'::jsonb,
   1.05,32.00,NOW())
ON CONFLICT (cloud_account_id, resource_id) DO NOTHING;"

# Cost breakdowns (last 3 days)
run_sql "INSERT INTO cost_breakdowns(id,organization_id,cloud_account_id,resource_id,provider,service_name,region,cost_date,usage_quantity,usage_unit,cost_amount,currency)
VALUES
  ('00000000-0000-0000-0000-000000000600','$ORG_ID','$AWS_ACCOUNT_ID','00000000-0000-0000-0000-000000000500','aws','EC2','us-east-1',CURRENT_DATE-2,24,'hours',12.50,'USD'),
  ('00000000-0000-0000-0000-000000000601','$ORG_ID','$AWS_ACCOUNT_ID','00000000-0000-0000-0000-000000000501','aws','RDS','us-east-1',CURRENT_DATE-2,24,'hours',9.75,'USD'),
  ('00000000-0000-0000-0000-000000000602','$ORG_ID','$AZURE_ACCOUNT_ID','00000000-0000-0000-0000-000000000510','azure','Compute','eastus',CURRENT_DATE-2,24,'hours',6.40,'USD'),
  ('00000000-0000-0000-0000-000000000603','$ORG_ID','$GCP_ACCOUNT_ID','00000000-0000-0000-0000-000000000520','gcp','Compute Engine','us-central1',CURRENT_DATE-2,24,'hours',3.25,'USD')
ON CONFLICT (id) DO NOTHING;"

# Recommendations
run_sql "INSERT INTO recommendations(id,organization_id,resource_id,recommendation_type,priority,potential_savings_monthly,potential_savings_yearly,implementation_effort,confidence_score,description,action_items)
VALUES
  ('00000000-0000-0000-0000-000000000700','$ORG_ID','00000000-0000-0000-0000-000000000510','rightsize_resource','medium',40.00,480.00,'medium',0.75,
   'Azure VM appears underutilized. Consider downsizing to reduce cost.',
   '[\"Review CPU/memory metrics\",\"Resize VM\",\"Monitor after change\"]'::jsonb),
  ('00000000-0000-0000-0000-000000000701','$ORG_ID','00000000-0000-0000-0000-000000000500','purchase_commitment','low',25.00,300.00,'low',0.90,
   'EC2 instance has stable usage. Consider a 1-year commitment to save on compute.',
   '[\"Confirm long-term need\",\"Purchase Savings Plan/RI\",\"Track utilization\"]'::jsonb)
ON CONFLICT (id) DO NOTHING;"

# Automation rule + one run
run_sql "INSERT INTO automation_rules(id,organization_id,name,description,rule_type,is_enabled,match_criteria,action_type,action_params,cron_schedule,requires_approval,created_by_id,next_run_at)
VALUES
  ('00000000-0000-0000-0000-000000000800','$ORG_ID','Stop non-prod nightly',
   'Automatically stop non-production compute outside business hours.',
   'schedule',true,
   '{\"tags\":{\"Environment\":\"development\"},\"resource_types\":[\"EC2\",\"ComputeEngine\"]}'::jsonb,
   'stop','{}'::jsonb,'0 1 * * *',false,'$ADMIN_USER_ID',NOW()+interval '6 hours')
ON CONFLICT (id) DO NOTHING;"

run_sql "INSERT INTO automation_rule_runs(id,automation_rule_id,status,matched_resources_count,affected_resources_count,execution_details,started_at,completed_at)
VALUES
  ('00000000-0000-0000-0000-000000000900','00000000-0000-0000-0000-000000000800','success',1,1,'{\"dry_run\":false}'::jsonb,NOW()-interval '2 hours',NOW()-interval '2 hours'+interval '1 minute')
ON CONFLICT (id) DO NOTHING;"

# Operations queue
run_sql "INSERT INTO operations_queue(id,organization_id,resource_id,operation_type,operation_params,status,priority,initiated_by_id,result_message)
VALUES
  ('00000000-0000-0000-0000-000000000a00','$ORG_ID','00000000-0000-0000-0000-000000000520','stop','{}'::jsonb,'queued',5,'$ADMIN_USER_ID','Queued stop operation.'),
  ('00000000-0000-0000-0000-000000000a01','$ORG_ID','00000000-0000-0000-0000-000000000500','tag','{\"tags\":{\"Owner\":\"platform\"}}'::jsonb,'success',7,'$ADMIN_USER_ID','Tags updated successfully.')
ON CONFLICT (id) DO NOTHING;"

# Activity + audit logs
run_sql "INSERT INTO activity_log(id,organization_id,user_id,action_type,resource_type,resource_id,entity_type,entity_id,changes,status,message)
VALUES
  ('00000000-0000-0000-0000-000000000b00','$ORG_ID','$ADMIN_USER_ID','cloud_account_linked','cloud_account','$AWS_ACCOUNT_ID','cloud_account','$AWS_ACCOUNT_ID','{\"provider\":\"aws\"}'::jsonb,'success','Linked AWS account Acme AWS Prod.'),
  ('00000000-0000-0000-0000-000000000b01','$ORG_ID','$ADMIN_USER_ID','resource_discovery_completed',NULL,NULL,'cloud_account','$AWS_ACCOUNT_ID','{\"resources_discovered\":2}'::jsonb,'success','Discovered 2 resources for AWS account.')
ON CONFLICT (id) DO NOTHING;"

run_sql "INSERT INTO audit_logs(id,organization_id,user_id,action,resource_type,resource_id,old_values,new_values)
VALUES
  ('00000000-0000-0000-0000-000000000c00','$ORG_ID','$ADMIN_USER_ID','update','resource','00000000-0000-0000-0000-000000000500',NULL,'{\"tags\":{\"Owner\":\"platform\"}}'::jsonb)
ON CONFLICT (id) DO NOTHING;"

# API key (hash is placeholder; backend should generate real keys and store hash)
run_sql "INSERT INTO api_keys(id,organization_id,user_id,key_hash,key_prefix,name,description,scopes,is_active)
VALUES
  ('00000000-0000-0000-0000-000000000d00','$ORG_ID','$ADMIN_USER_ID',
   'sha256:seed_demo_only_do_not_use_in_prod','crm_demo_','Acme Demo Key',
   'Development seed API key for local testing (placeholder hash).',
   '[\"read:resources\",\"read:costs\",\"write:operations\"]'::jsonb,true)
ON CONFLICT (key_hash) DO NOTHING;"

echo "Seed completed successfully."
echo ""
echo "Demo credentials:"
echo "  admin@acme.com / password"
echo "  member@acme.com / password"
