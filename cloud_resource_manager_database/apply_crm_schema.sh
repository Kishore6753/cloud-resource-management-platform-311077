#!/usr/bin/env bash
set -euo pipefail

# Cloud Resource Manager - Schema apply (idempotent)
# Uses db_connection.txt as the authoritative connection reference.
#
# Note: This script is intentionally verbose and runs statements one-at-a-time
# to keep debugging simple and to match operational guidance for this project.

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

echo "Applying Cloud Resource Manager schema to: $CONN_URL"

# Extensions
run_sql "CREATE EXTENSION IF NOT EXISTS pgcrypto;"

# 1) users
run_sql "CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) UNIQUE NOT NULL,
  username VARCHAR(100) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(255),
  avatar_url VARCHAR(500),
  role VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (role IN ('admin','user','viewer')),
  is_active BOOLEAN DEFAULT true,
  email_verified BOOLEAN DEFAULT false,
  verification_token VARCHAR(255),
  reset_password_token VARCHAR(255),
  reset_password_expires TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);"
run_sql "CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);"
run_sql "CREATE INDEX IF NOT EXISTS idx_users_is_active ON users(is_active);"

# 2) organizations
run_sql "CREATE TABLE IF NOT EXISTS organizations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(255) NOT NULL,
  slug VARCHAR(100) UNIQUE NOT NULL,
  description TEXT,
  owner_id UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  settings JSONB DEFAULT '{}'::jsonb,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_organizations_owner ON organizations(owner_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_organizations_slug ON organizations(slug);"

# 3) user_organization_members
run_sql "CREATE TABLE IF NOT EXISTS user_organization_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  role VARCHAR(20) NOT NULL DEFAULT 'member' CHECK (role IN ('admin','member','viewer')),
  joined_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, organization_id)
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_uom_user ON user_organization_members(user_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_uom_org ON user_organization_members(organization_id);"

# 4) cloud_accounts
run_sql "CREATE TABLE IF NOT EXISTS cloud_accounts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  provider VARCHAR(20) NOT NULL CHECK (provider IN ('aws','azure','gcp')),
  account_name VARCHAR(255) NOT NULL,
  account_number VARCHAR(100),
  account_email VARCHAR(255),
  is_active BOOLEAN DEFAULT true,
  sync_frequency INTEGER DEFAULT 360,
  last_sync_at TIMESTAMP,
  next_sync_at TIMESTAMP,
  sync_status VARCHAR(50) DEFAULT 'pending',
  sync_error TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(organization_id, provider, account_number)
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cloud_accounts_org ON cloud_accounts(organization_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cloud_accounts_provider ON cloud_accounts(provider);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cloud_accounts_next_sync ON cloud_accounts(next_sync_at) WHERE is_active = true;"

# 5) cloud_credentials
run_sql "CREATE TABLE IF NOT EXISTS cloud_credentials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cloud_account_id UUID NOT NULL REFERENCES cloud_accounts(id) ON DELETE CASCADE,
  provider_type VARCHAR(20) NOT NULL CHECK (provider_type IN ('aws','azure','gcp')),
  credential_type VARCHAR(50) NOT NULL,
  encrypted_credential BYTEA NOT NULL,
  is_valid BOOLEAN DEFAULT true,
  last_verified_at TIMESTAMP,
  verification_error TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cloud_credentials_account ON cloud_credentials(cloud_account_id);"

# 6) resources
run_sql "CREATE TABLE IF NOT EXISTS resources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  cloud_account_id UUID NOT NULL REFERENCES cloud_accounts(id) ON DELETE CASCADE,
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  resource_id VARCHAR(255) NOT NULL,
  resource_name VARCHAR(255),
  resource_type VARCHAR(100) NOT NULL,
  provider VARCHAR(20) NOT NULL CHECK (provider IN ('aws','azure','gcp')),
  region VARCHAR(50) NOT NULL,
  state VARCHAR(50) NOT NULL,
  resource_metadata JSONB DEFAULT '{}'::jsonb,
  tags JSONB DEFAULT '{}'::jsonb,
  cost_daily DECIMAL(12,2) DEFAULT 0,
  cost_monthly DECIMAL(12,2) DEFAULT 0,
  last_synced_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(cloud_account_id, resource_id)
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_org ON resources(organization_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_account ON resources(cloud_account_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_provider ON resources(provider);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_type ON resources(resource_type);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_region ON resources(region);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_state ON resources(state);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_tags ON resources USING GIN(tags);"
run_sql "CREATE INDEX IF NOT EXISTS idx_resources_last_synced ON resources(last_synced_at);"

# 7) cost_breakdowns
run_sql "CREATE TABLE IF NOT EXISTS cost_breakdowns (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  cloud_account_id UUID NOT NULL REFERENCES cloud_accounts(id) ON DELETE CASCADE,
  resource_id UUID REFERENCES resources(id) ON DELETE SET NULL,
  provider VARCHAR(20) NOT NULL CHECK (provider IN ('aws','azure','gcp')),
  service_name VARCHAR(100) NOT NULL,
  region VARCHAR(50) NOT NULL,
  cost_date DATE NOT NULL,
  usage_quantity DECIMAL(15,2) DEFAULT 0,
  usage_unit VARCHAR(50),
  cost_amount DECIMAL(12,2) NOT NULL,
  currency VARCHAR(3) DEFAULT 'USD',
  created_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cost_breakdowns_org_date ON cost_breakdowns(organization_id, cost_date DESC);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cost_breakdowns_account ON cost_breakdowns(cloud_account_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cost_breakdowns_resource ON cost_breakdowns(resource_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cost_breakdowns_provider ON cost_breakdowns(provider);"
run_sql "CREATE INDEX IF NOT EXISTS idx_cost_breakdowns_service ON cost_breakdowns(service_name);"

# 8) recommendations
run_sql "CREATE TABLE IF NOT EXISTS recommendations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  resource_id UUID NOT NULL REFERENCES resources(id) ON DELETE CASCADE,
  recommendation_type VARCHAR(50) NOT NULL,
  priority VARCHAR(20) NOT NULL CHECK (priority IN ('low','medium','high','critical')),
  potential_savings_monthly DECIMAL(12,2) DEFAULT 0,
  potential_savings_yearly DECIMAL(12,2) DEFAULT 0,
  implementation_effort VARCHAR(20) CHECK (implementation_effort IN ('low','medium','high')),
  confidence_score DECIMAL(3,2) DEFAULT 0.5,
  description TEXT NOT NULL,
  action_items JSONB DEFAULT '[]'::jsonb,
  is_dismissed BOOLEAN DEFAULT false,
  dismissed_at TIMESTAMP,
  dismissed_by_id UUID REFERENCES users(id),
  dismissal_reason TEXT,
  is_applied BOOLEAN DEFAULT false,
  applied_at TIMESTAMP,
  applied_by_id UUID REFERENCES users(id),
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_recommendations_org ON recommendations(organization_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_recommendations_resource ON recommendations(resource_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_recommendations_priority ON recommendations(priority);"
run_sql "CREATE INDEX IF NOT EXISTS idx_recommendations_dismissed ON recommendations(is_dismissed);"
run_sql "CREATE INDEX IF NOT EXISTS idx_recommendations_savings ON recommendations(potential_savings_yearly DESC);"

# 9) automation_rules
run_sql "CREATE TABLE IF NOT EXISTS automation_rules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  rule_type VARCHAR(50) NOT NULL,
  is_enabled BOOLEAN DEFAULT true,
  match_criteria JSONB NOT NULL DEFAULT '{}'::jsonb,
  action_type VARCHAR(50) NOT NULL,
  action_params JSONB DEFAULT '{}'::jsonb,
  cron_schedule VARCHAR(100),
  requires_approval BOOLEAN DEFAULT false,
  last_run_at TIMESTAMP,
  next_run_at TIMESTAMP,
  run_count INTEGER DEFAULT 0,
  success_count INTEGER DEFAULT 0,
  failure_count INTEGER DEFAULT 0,
  created_by_id UUID REFERENCES users(id),
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_automation_rules_org ON automation_rules(organization_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_automation_rules_enabled ON automation_rules(organization_id, is_enabled);"
run_sql "CREATE INDEX IF NOT EXISTS idx_automation_rules_next_run ON automation_rules(next_run_at) WHERE is_enabled = true;"

# 10) automation_rule_runs
run_sql "CREATE TABLE IF NOT EXISTS automation_rule_runs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  automation_rule_id UUID NOT NULL REFERENCES automation_rules(id) ON DELETE CASCADE,
  status VARCHAR(20) NOT NULL CHECK (status IN ('scheduled','running','success','failed','cancelled')),
  matched_resources_count INTEGER DEFAULT 0,
  affected_resources_count INTEGER DEFAULT 0,
  error_message TEXT,
  execution_details JSONB DEFAULT '{}'::jsonb,
  started_at TIMESTAMP DEFAULT NOW(),
  completed_at TIMESTAMP
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_automation_runs_rule ON automation_rule_runs(automation_rule_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_automation_runs_status ON automation_rule_runs(status);"
run_sql "CREATE INDEX IF NOT EXISTS idx_automation_runs_started ON automation_rule_runs(started_at DESC);"

# 11) operations_queue
run_sql "CREATE TABLE IF NOT EXISTS operations_queue (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  resource_id UUID NOT NULL REFERENCES resources(id) ON DELETE CASCADE,
  operation_type VARCHAR(50) NOT NULL,
  operation_params JSONB DEFAULT '{}'::jsonb,
  status VARCHAR(20) NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','running','success','failed','cancelled','pending_approval')),
  priority INTEGER DEFAULT 5,
  initiated_by_id UUID NOT NULL REFERENCES users(id),
  approved_by_id UUID REFERENCES users(id),
  approval_notes TEXT,
  result_message TEXT,
  result_data JSONB,
  retry_count INTEGER DEFAULT 0,
  max_retries INTEGER DEFAULT 3,
  created_at TIMESTAMP DEFAULT NOW(),
  executed_at TIMESTAMP,
  completed_at TIMESTAMP
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_operations_queue_org ON operations_queue(organization_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_operations_queue_resource ON operations_queue(resource_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_operations_queue_status ON operations_queue(status);"
run_sql "CREATE INDEX IF NOT EXISTS idx_operations_queue_created ON operations_queue(created_at DESC);"

# 12) activity_log
run_sql "CREATE TABLE IF NOT EXISTS activity_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  action_type VARCHAR(100) NOT NULL,
  resource_type VARCHAR(50),
  resource_id VARCHAR(255),
  entity_type VARCHAR(50),
  entity_id VARCHAR(255),
  changes JSONB,
  status VARCHAR(20) NOT NULL CHECK (status IN ('success','warning','error')),
  message TEXT NOT NULL,
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_activity_log_org_time ON activity_log(organization_id, created_at DESC);"
run_sql "CREATE INDEX IF NOT EXISTS idx_activity_log_user ON activity_log(user_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_activity_log_action ON activity_log(action_type);"
run_sql "CREATE INDEX IF NOT EXISTS idx_activity_log_status ON activity_log(status);"

# 13) audit_logs
run_sql "CREATE TABLE IF NOT EXISTS audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  action VARCHAR(100) NOT NULL,
  resource_type VARCHAR(50) NOT NULL,
  resource_id VARCHAR(255) NOT NULL,
  old_values JSONB,
  new_values JSONB,
  ip_address INET,
  user_agent TEXT,
  timestamp TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_audit_logs_org_time ON audit_logs(organization_id, timestamp DESC);"
run_sql "CREATE INDEX IF NOT EXISTS idx_audit_logs_user ON audit_logs(user_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_audit_logs_resource ON audit_logs(resource_type, resource_id);"

# 14) api_keys
run_sql "CREATE TABLE IF NOT EXISTS api_keys (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  key_hash VARCHAR(255) UNIQUE NOT NULL,
  key_prefix VARCHAR(20) NOT NULL,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  scopes JSONB DEFAULT '[]'::jsonb,
  is_active BOOLEAN DEFAULT true,
  last_used_at TIMESTAMP,
  expires_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);"
run_sql "CREATE INDEX IF NOT EXISTS idx_api_keys_org ON api_keys(organization_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_api_keys_user ON api_keys(user_id);"
run_sql "CREATE INDEX IF NOT EXISTS idx_api_keys_hash ON api_keys(key_hash);"

echo "Schema apply completed successfully."
