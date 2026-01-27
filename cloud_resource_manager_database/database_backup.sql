--
-- PostgreSQL database dump
--

\restrict WfEkem3oXvRbldhLo8osxfibH9v4wVG7z30Kee1mE4dgz0vFIxkZmaTXlFsIiOG

-- Dumped from database version 16.11 (Ubuntu 16.11-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.11 (Ubuntu 16.11-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

DROP DATABASE IF EXISTS myapp;
--
-- Name: myapp; Type: DATABASE; Schema: -; Owner: postgres
--

CREATE DATABASE myapp WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'en_US.UTF-8';


ALTER DATABASE myapp OWNER TO postgres;

\unrestrict WfEkem3oXvRbldhLo8osxfibH9v4wVG7z30Kee1mE4dgz0vFIxkZmaTXlFsIiOG
\connect myapp
\restrict WfEkem3oXvRbldhLo8osxfibH9v4wVG7z30Kee1mE4dgz0vFIxkZmaTXlFsIiOG

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: activity_log; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.activity_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid,
    action_type character varying(100) NOT NULL,
    resource_type character varying(50),
    resource_id character varying(255),
    entity_type character varying(50),
    entity_id character varying(255),
    changes jsonb,
    status character varying(20) NOT NULL,
    message text NOT NULL,
    ip_address inet,
    user_agent text,
    created_at timestamp without time zone DEFAULT now(),
    CONSTRAINT activity_log_status_check CHECK (((status)::text = ANY ((ARRAY['success'::character varying, 'warning'::character varying, 'error'::character varying])::text[])))
);


ALTER TABLE public.activity_log OWNER TO appuser;

--
-- Name: api_keys; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.api_keys (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid NOT NULL,
    key_hash character varying(255) NOT NULL,
    key_prefix character varying(20) NOT NULL,
    name character varying(255) NOT NULL,
    description text,
    scopes jsonb DEFAULT '[]'::jsonb,
    is_active boolean DEFAULT true,
    last_used_at timestamp without time zone,
    expires_at timestamp without time zone,
    created_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.api_keys OWNER TO appuser;

--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.audit_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid,
    action character varying(100) NOT NULL,
    resource_type character varying(50) NOT NULL,
    resource_id character varying(255) NOT NULL,
    old_values jsonb,
    new_values jsonb,
    ip_address inet,
    user_agent text,
    "timestamp" timestamp without time zone DEFAULT now()
);


ALTER TABLE public.audit_logs OWNER TO appuser;

--
-- Name: automation_rule_runs; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.automation_rule_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    automation_rule_id uuid NOT NULL,
    status character varying(20) NOT NULL,
    matched_resources_count integer DEFAULT 0,
    affected_resources_count integer DEFAULT 0,
    error_message text,
    execution_details jsonb DEFAULT '{}'::jsonb,
    started_at timestamp without time zone DEFAULT now(),
    completed_at timestamp without time zone,
    CONSTRAINT automation_rule_runs_status_check CHECK (((status)::text = ANY ((ARRAY['scheduled'::character varying, 'running'::character varying, 'success'::character varying, 'failed'::character varying, 'cancelled'::character varying])::text[])))
);


ALTER TABLE public.automation_rule_runs OWNER TO appuser;

--
-- Name: automation_rules; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.automation_rules (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name character varying(255) NOT NULL,
    description text,
    rule_type character varying(50) NOT NULL,
    is_enabled boolean DEFAULT true,
    match_criteria jsonb DEFAULT '{}'::jsonb NOT NULL,
    action_type character varying(50) NOT NULL,
    action_params jsonb DEFAULT '{}'::jsonb,
    cron_schedule character varying(100),
    requires_approval boolean DEFAULT false,
    last_run_at timestamp without time zone,
    next_run_at timestamp without time zone,
    run_count integer DEFAULT 0,
    success_count integer DEFAULT 0,
    failure_count integer DEFAULT 0,
    created_by_id uuid,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.automation_rules OWNER TO appuser;

--
-- Name: cloud_accounts; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.cloud_accounts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    provider character varying(20) NOT NULL,
    account_name character varying(255) NOT NULL,
    account_number character varying(100),
    account_email character varying(255),
    is_active boolean DEFAULT true,
    sync_frequency integer DEFAULT 360,
    last_sync_at timestamp without time zone,
    next_sync_at timestamp without time zone,
    sync_status character varying(50) DEFAULT 'pending'::character varying,
    sync_error text,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    CONSTRAINT cloud_accounts_provider_check CHECK (((provider)::text = ANY ((ARRAY['aws'::character varying, 'azure'::character varying, 'gcp'::character varying])::text[])))
);


ALTER TABLE public.cloud_accounts OWNER TO appuser;

--
-- Name: cloud_credentials; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.cloud_credentials (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    cloud_account_id uuid NOT NULL,
    provider_type character varying(20) NOT NULL,
    credential_type character varying(50) NOT NULL,
    encrypted_credential bytea NOT NULL,
    is_valid boolean DEFAULT true,
    last_verified_at timestamp without time zone,
    verification_error text,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    CONSTRAINT cloud_credentials_provider_type_check CHECK (((provider_type)::text = ANY ((ARRAY['aws'::character varying, 'azure'::character varying, 'gcp'::character varying])::text[])))
);


ALTER TABLE public.cloud_credentials OWNER TO appuser;

--
-- Name: cost_breakdowns; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.cost_breakdowns (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    cloud_account_id uuid NOT NULL,
    resource_id uuid,
    provider character varying(20) NOT NULL,
    service_name character varying(100) NOT NULL,
    region character varying(50) NOT NULL,
    cost_date date NOT NULL,
    usage_quantity numeric(15,2) DEFAULT 0,
    usage_unit character varying(50),
    cost_amount numeric(12,2) NOT NULL,
    currency character varying(3) DEFAULT 'USD'::character varying,
    created_at timestamp without time zone DEFAULT now(),
    CONSTRAINT cost_breakdowns_provider_check CHECK (((provider)::text = ANY ((ARRAY['aws'::character varying, 'azure'::character varying, 'gcp'::character varying])::text[])))
);


ALTER TABLE public.cost_breakdowns OWNER TO appuser;

--
-- Name: operations_queue; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.operations_queue (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    resource_id uuid NOT NULL,
    operation_type character varying(50) NOT NULL,
    operation_params jsonb DEFAULT '{}'::jsonb,
    status character varying(20) DEFAULT 'queued'::character varying NOT NULL,
    priority integer DEFAULT 5,
    initiated_by_id uuid NOT NULL,
    approved_by_id uuid,
    approval_notes text,
    result_message text,
    result_data jsonb,
    retry_count integer DEFAULT 0,
    max_retries integer DEFAULT 3,
    created_at timestamp without time zone DEFAULT now(),
    executed_at timestamp without time zone,
    completed_at timestamp without time zone,
    CONSTRAINT operations_queue_status_check CHECK (((status)::text = ANY ((ARRAY['queued'::character varying, 'running'::character varying, 'success'::character varying, 'failed'::character varying, 'cancelled'::character varying, 'pending_approval'::character varying])::text[])))
);


ALTER TABLE public.operations_queue OWNER TO appuser;

--
-- Name: organizations; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.organizations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(255) NOT NULL,
    slug character varying(100) NOT NULL,
    description text,
    owner_id uuid NOT NULL,
    settings jsonb DEFAULT '{}'::jsonb,
    is_active boolean DEFAULT true,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now()
);


ALTER TABLE public.organizations OWNER TO appuser;

--
-- Name: recommendations; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.recommendations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    resource_id uuid NOT NULL,
    recommendation_type character varying(50) NOT NULL,
    priority character varying(20) NOT NULL,
    potential_savings_monthly numeric(12,2) DEFAULT 0,
    potential_savings_yearly numeric(12,2) DEFAULT 0,
    implementation_effort character varying(20),
    confidence_score numeric(3,2) DEFAULT 0.5,
    description text NOT NULL,
    action_items jsonb DEFAULT '[]'::jsonb,
    is_dismissed boolean DEFAULT false,
    dismissed_at timestamp without time zone,
    dismissed_by_id uuid,
    dismissal_reason text,
    is_applied boolean DEFAULT false,
    applied_at timestamp without time zone,
    applied_by_id uuid,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    CONSTRAINT recommendations_implementation_effort_check CHECK (((implementation_effort)::text = ANY ((ARRAY['low'::character varying, 'medium'::character varying, 'high'::character varying])::text[]))),
    CONSTRAINT recommendations_priority_check CHECK (((priority)::text = ANY ((ARRAY['low'::character varying, 'medium'::character varying, 'high'::character varying, 'critical'::character varying])::text[])))
);


ALTER TABLE public.recommendations OWNER TO appuser;

--
-- Name: resources; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.resources (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    cloud_account_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    resource_id character varying(255) NOT NULL,
    resource_name character varying(255),
    resource_type character varying(100) NOT NULL,
    provider character varying(20) NOT NULL,
    region character varying(50) NOT NULL,
    state character varying(50) NOT NULL,
    resource_metadata jsonb DEFAULT '{}'::jsonb,
    tags jsonb DEFAULT '{}'::jsonb,
    cost_daily numeric(12,2) DEFAULT 0,
    cost_monthly numeric(12,2) DEFAULT 0,
    last_synced_at timestamp without time zone,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    CONSTRAINT resources_provider_check CHECK (((provider)::text = ANY ((ARRAY['aws'::character varying, 'azure'::character varying, 'gcp'::character varying])::text[])))
);


ALTER TABLE public.resources OWNER TO appuser;

--
-- Name: user_organization_members; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.user_organization_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    role character varying(20) DEFAULT 'member'::character varying NOT NULL,
    joined_at timestamp without time zone DEFAULT now(),
    CONSTRAINT user_organization_members_role_check CHECK (((role)::text = ANY ((ARRAY['admin'::character varying, 'member'::character varying, 'viewer'::character varying])::text[])))
);


ALTER TABLE public.user_organization_members OWNER TO appuser;

--
-- Name: users; Type: TABLE; Schema: public; Owner: appuser
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email character varying(255) NOT NULL,
    username character varying(100) NOT NULL,
    password_hash character varying(255) NOT NULL,
    full_name character varying(255),
    avatar_url character varying(500),
    role character varying(20) DEFAULT 'user'::character varying NOT NULL,
    is_active boolean DEFAULT true,
    email_verified boolean DEFAULT false,
    verification_token character varying(255),
    reset_password_token character varying(255),
    reset_password_expires timestamp without time zone,
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['admin'::character varying, 'user'::character varying, 'viewer'::character varying])::text[])))
);


ALTER TABLE public.users OWNER TO appuser;

--
-- Data for Name: activity_log; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.activity_log (id, organization_id, user_id, action_type, resource_type, resource_id, entity_type, entity_id, changes, status, message, ip_address, user_agent, created_at) FROM stdin;
\.


--
-- Data for Name: api_keys; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.api_keys (id, organization_id, user_id, key_hash, key_prefix, name, description, scopes, is_active, last_used_at, expires_at, created_at) FROM stdin;
\.


--
-- Data for Name: audit_logs; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.audit_logs (id, organization_id, user_id, action, resource_type, resource_id, old_values, new_values, ip_address, user_agent, "timestamp") FROM stdin;
\.


--
-- Data for Name: automation_rule_runs; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.automation_rule_runs (id, automation_rule_id, status, matched_resources_count, affected_resources_count, error_message, execution_details, started_at, completed_at) FROM stdin;
\.


--
-- Data for Name: automation_rules; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.automation_rules (id, organization_id, name, description, rule_type, is_enabled, match_criteria, action_type, action_params, cron_schedule, requires_approval, last_run_at, next_run_at, run_count, success_count, failure_count, created_by_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: cloud_accounts; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.cloud_accounts (id, organization_id, provider, account_name, account_number, account_email, is_active, sync_frequency, last_sync_at, next_sync_at, sync_status, sync_error, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: cloud_credentials; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.cloud_credentials (id, cloud_account_id, provider_type, credential_type, encrypted_credential, is_valid, last_verified_at, verification_error, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: cost_breakdowns; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.cost_breakdowns (id, organization_id, cloud_account_id, resource_id, provider, service_name, region, cost_date, usage_quantity, usage_unit, cost_amount, currency, created_at) FROM stdin;
\.


--
-- Data for Name: operations_queue; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.operations_queue (id, organization_id, resource_id, operation_type, operation_params, status, priority, initiated_by_id, approved_by_id, approval_notes, result_message, result_data, retry_count, max_retries, created_at, executed_at, completed_at) FROM stdin;
\.


--
-- Data for Name: organizations; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.organizations (id, name, slug, description, owner_id, settings, is_active, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: recommendations; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.recommendations (id, organization_id, resource_id, recommendation_type, priority, potential_savings_monthly, potential_savings_yearly, implementation_effort, confidence_score, description, action_items, is_dismissed, dismissed_at, dismissed_by_id, dismissal_reason, is_applied, applied_at, applied_by_id, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: resources; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.resources (id, cloud_account_id, organization_id, resource_id, resource_name, resource_type, provider, region, state, resource_metadata, tags, cost_daily, cost_monthly, last_synced_at, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: user_organization_members; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.user_organization_members (id, user_id, organization_id, role, joined_at) FROM stdin;
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: appuser
--

COPY public.users (id, email, username, password_hash, full_name, avatar_url, role, is_active, email_verified, verification_token, reset_password_token, reset_password_expires, created_at, updated_at) FROM stdin;
\.


--
-- Name: activity_log activity_log_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.activity_log
    ADD CONSTRAINT activity_log_pkey PRIMARY KEY (id);


--
-- Name: api_keys api_keys_key_hash_key; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_key_hash_key UNIQUE (key_hash);


--
-- Name: api_keys api_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_pkey PRIMARY KEY (id);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: automation_rule_runs automation_rule_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.automation_rule_runs
    ADD CONSTRAINT automation_rule_runs_pkey PRIMARY KEY (id);


--
-- Name: automation_rules automation_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.automation_rules
    ADD CONSTRAINT automation_rules_pkey PRIMARY KEY (id);


--
-- Name: cloud_accounts cloud_accounts_organization_id_provider_account_number_key; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cloud_accounts
    ADD CONSTRAINT cloud_accounts_organization_id_provider_account_number_key UNIQUE (organization_id, provider, account_number);


--
-- Name: cloud_accounts cloud_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cloud_accounts
    ADD CONSTRAINT cloud_accounts_pkey PRIMARY KEY (id);


--
-- Name: cloud_credentials cloud_credentials_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cloud_credentials
    ADD CONSTRAINT cloud_credentials_pkey PRIMARY KEY (id);


--
-- Name: cost_breakdowns cost_breakdowns_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cost_breakdowns
    ADD CONSTRAINT cost_breakdowns_pkey PRIMARY KEY (id);


--
-- Name: operations_queue operations_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.operations_queue
    ADD CONSTRAINT operations_queue_pkey PRIMARY KEY (id);


--
-- Name: organizations organizations_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_pkey PRIMARY KEY (id);


--
-- Name: organizations organizations_slug_key; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_slug_key UNIQUE (slug);


--
-- Name: recommendations recommendations_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.recommendations
    ADD CONSTRAINT recommendations_pkey PRIMARY KEY (id);


--
-- Name: resources resources_cloud_account_id_resource_id_key; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT resources_cloud_account_id_resource_id_key UNIQUE (cloud_account_id, resource_id);


--
-- Name: resources resources_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT resources_pkey PRIMARY KEY (id);


--
-- Name: user_organization_members user_organization_members_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.user_organization_members
    ADD CONSTRAINT user_organization_members_pkey PRIMARY KEY (id);


--
-- Name: user_organization_members user_organization_members_user_id_organization_id_key; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.user_organization_members
    ADD CONSTRAINT user_organization_members_user_id_organization_id_key UNIQUE (user_id, organization_id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: users users_username_key; Type: CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_username_key UNIQUE (username);


--
-- Name: idx_activity_log_action; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_activity_log_action ON public.activity_log USING btree (action_type);


--
-- Name: idx_activity_log_org_time; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_activity_log_org_time ON public.activity_log USING btree (organization_id, created_at DESC);


--
-- Name: idx_activity_log_status; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_activity_log_status ON public.activity_log USING btree (status);


--
-- Name: idx_activity_log_user; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_activity_log_user ON public.activity_log USING btree (user_id);


--
-- Name: idx_api_keys_hash; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_api_keys_hash ON public.api_keys USING btree (key_hash);


--
-- Name: idx_api_keys_org; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_api_keys_org ON public.api_keys USING btree (organization_id);


--
-- Name: idx_api_keys_user; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_api_keys_user ON public.api_keys USING btree (user_id);


--
-- Name: idx_audit_logs_org_time; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_audit_logs_org_time ON public.audit_logs USING btree (organization_id, "timestamp" DESC);


--
-- Name: idx_audit_logs_resource; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_audit_logs_resource ON public.audit_logs USING btree (resource_type, resource_id);


--
-- Name: idx_audit_logs_user; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_audit_logs_user ON public.audit_logs USING btree (user_id);


--
-- Name: idx_automation_rules_enabled; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_automation_rules_enabled ON public.automation_rules USING btree (organization_id, is_enabled);


--
-- Name: idx_automation_rules_next_run; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_automation_rules_next_run ON public.automation_rules USING btree (next_run_at) WHERE (is_enabled = true);


--
-- Name: idx_automation_rules_org; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_automation_rules_org ON public.automation_rules USING btree (organization_id);


--
-- Name: idx_automation_runs_rule; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_automation_runs_rule ON public.automation_rule_runs USING btree (automation_rule_id);


--
-- Name: idx_automation_runs_started; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_automation_runs_started ON public.automation_rule_runs USING btree (started_at DESC);


--
-- Name: idx_automation_runs_status; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_automation_runs_status ON public.automation_rule_runs USING btree (status);


--
-- Name: idx_cloud_accounts_next_sync; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cloud_accounts_next_sync ON public.cloud_accounts USING btree (next_sync_at) WHERE (is_active = true);


--
-- Name: idx_cloud_accounts_org; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cloud_accounts_org ON public.cloud_accounts USING btree (organization_id);


--
-- Name: idx_cloud_accounts_provider; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cloud_accounts_provider ON public.cloud_accounts USING btree (provider);


--
-- Name: idx_cloud_credentials_account; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cloud_credentials_account ON public.cloud_credentials USING btree (cloud_account_id);


--
-- Name: idx_cost_breakdowns_account; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cost_breakdowns_account ON public.cost_breakdowns USING btree (cloud_account_id);


--
-- Name: idx_cost_breakdowns_org_date; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cost_breakdowns_org_date ON public.cost_breakdowns USING btree (organization_id, cost_date DESC);


--
-- Name: idx_cost_breakdowns_provider; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cost_breakdowns_provider ON public.cost_breakdowns USING btree (provider);


--
-- Name: idx_cost_breakdowns_resource; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cost_breakdowns_resource ON public.cost_breakdowns USING btree (resource_id);


--
-- Name: idx_cost_breakdowns_service; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_cost_breakdowns_service ON public.cost_breakdowns USING btree (service_name);


--
-- Name: idx_operations_queue_created; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_operations_queue_created ON public.operations_queue USING btree (created_at DESC);


--
-- Name: idx_operations_queue_org; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_operations_queue_org ON public.operations_queue USING btree (organization_id);


--
-- Name: idx_operations_queue_resource; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_operations_queue_resource ON public.operations_queue USING btree (resource_id);


--
-- Name: idx_operations_queue_status; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_operations_queue_status ON public.operations_queue USING btree (status);


--
-- Name: idx_organizations_owner; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_organizations_owner ON public.organizations USING btree (owner_id);


--
-- Name: idx_organizations_slug; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_organizations_slug ON public.organizations USING btree (slug);


--
-- Name: idx_recommendations_dismissed; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_recommendations_dismissed ON public.recommendations USING btree (is_dismissed);


--
-- Name: idx_recommendations_org; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_recommendations_org ON public.recommendations USING btree (organization_id);


--
-- Name: idx_recommendations_priority; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_recommendations_priority ON public.recommendations USING btree (priority);


--
-- Name: idx_recommendations_resource; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_recommendations_resource ON public.recommendations USING btree (resource_id);


--
-- Name: idx_recommendations_savings; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_recommendations_savings ON public.recommendations USING btree (potential_savings_yearly DESC);


--
-- Name: idx_resources_account; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_account ON public.resources USING btree (cloud_account_id);


--
-- Name: idx_resources_last_synced; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_last_synced ON public.resources USING btree (last_synced_at);


--
-- Name: idx_resources_org; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_org ON public.resources USING btree (organization_id);


--
-- Name: idx_resources_provider; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_provider ON public.resources USING btree (provider);


--
-- Name: idx_resources_region; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_region ON public.resources USING btree (region);


--
-- Name: idx_resources_state; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_state ON public.resources USING btree (state);


--
-- Name: idx_resources_tags; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_tags ON public.resources USING gin (tags);


--
-- Name: idx_resources_type; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_resources_type ON public.resources USING btree (resource_type);


--
-- Name: idx_uom_org; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_uom_org ON public.user_organization_members USING btree (organization_id);


--
-- Name: idx_uom_user; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_uom_user ON public.user_organization_members USING btree (user_id);


--
-- Name: idx_users_email; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_users_email ON public.users USING btree (email);


--
-- Name: idx_users_is_active; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_users_is_active ON public.users USING btree (is_active);


--
-- Name: idx_users_username; Type: INDEX; Schema: public; Owner: appuser
--

CREATE INDEX idx_users_username ON public.users USING btree (username);


--
-- Name: activity_log activity_log_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.activity_log
    ADD CONSTRAINT activity_log_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: activity_log activity_log_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.activity_log
    ADD CONSTRAINT activity_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: api_keys api_keys_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: api_keys api_keys_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: audit_logs audit_logs_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: audit_logs audit_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: automation_rule_runs automation_rule_runs_automation_rule_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.automation_rule_runs
    ADD CONSTRAINT automation_rule_runs_automation_rule_id_fkey FOREIGN KEY (automation_rule_id) REFERENCES public.automation_rules(id) ON DELETE CASCADE;


--
-- Name: automation_rules automation_rules_created_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.automation_rules
    ADD CONSTRAINT automation_rules_created_by_id_fkey FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: automation_rules automation_rules_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.automation_rules
    ADD CONSTRAINT automation_rules_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: cloud_accounts cloud_accounts_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cloud_accounts
    ADD CONSTRAINT cloud_accounts_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: cloud_credentials cloud_credentials_cloud_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cloud_credentials
    ADD CONSTRAINT cloud_credentials_cloud_account_id_fkey FOREIGN KEY (cloud_account_id) REFERENCES public.cloud_accounts(id) ON DELETE CASCADE;


--
-- Name: cost_breakdowns cost_breakdowns_cloud_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cost_breakdowns
    ADD CONSTRAINT cost_breakdowns_cloud_account_id_fkey FOREIGN KEY (cloud_account_id) REFERENCES public.cloud_accounts(id) ON DELETE CASCADE;


--
-- Name: cost_breakdowns cost_breakdowns_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cost_breakdowns
    ADD CONSTRAINT cost_breakdowns_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: cost_breakdowns cost_breakdowns_resource_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.cost_breakdowns
    ADD CONSTRAINT cost_breakdowns_resource_id_fkey FOREIGN KEY (resource_id) REFERENCES public.resources(id) ON DELETE SET NULL;


--
-- Name: operations_queue operations_queue_approved_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.operations_queue
    ADD CONSTRAINT operations_queue_approved_by_id_fkey FOREIGN KEY (approved_by_id) REFERENCES public.users(id);


--
-- Name: operations_queue operations_queue_initiated_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.operations_queue
    ADD CONSTRAINT operations_queue_initiated_by_id_fkey FOREIGN KEY (initiated_by_id) REFERENCES public.users(id);


--
-- Name: operations_queue operations_queue_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.operations_queue
    ADD CONSTRAINT operations_queue_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: operations_queue operations_queue_resource_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.operations_queue
    ADD CONSTRAINT operations_queue_resource_id_fkey FOREIGN KEY (resource_id) REFERENCES public.resources(id) ON DELETE CASCADE;


--
-- Name: organizations organizations_owner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: recommendations recommendations_applied_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.recommendations
    ADD CONSTRAINT recommendations_applied_by_id_fkey FOREIGN KEY (applied_by_id) REFERENCES public.users(id);


--
-- Name: recommendations recommendations_dismissed_by_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.recommendations
    ADD CONSTRAINT recommendations_dismissed_by_id_fkey FOREIGN KEY (dismissed_by_id) REFERENCES public.users(id);


--
-- Name: recommendations recommendations_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.recommendations
    ADD CONSTRAINT recommendations_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: recommendations recommendations_resource_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.recommendations
    ADD CONSTRAINT recommendations_resource_id_fkey FOREIGN KEY (resource_id) REFERENCES public.resources(id) ON DELETE CASCADE;


--
-- Name: resources resources_cloud_account_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT resources_cloud_account_id_fkey FOREIGN KEY (cloud_account_id) REFERENCES public.cloud_accounts(id) ON DELETE CASCADE;


--
-- Name: resources resources_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT resources_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: user_organization_members user_organization_members_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.user_organization_members
    ADD CONSTRAINT user_organization_members_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: user_organization_members user_organization_members_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: appuser
--

ALTER TABLE ONLY public.user_organization_members
    ADD CONSTRAINT user_organization_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: DATABASE myapp; Type: ACL; Schema: -; Owner: postgres
--

GRANT ALL ON DATABASE myapp TO appuser;


--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: pg_database_owner
--

GRANT ALL ON SCHEMA public TO appuser;


--
-- Name: FUNCTION armor(bytea); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.armor(bytea) TO appuser;


--
-- Name: FUNCTION armor(bytea, text[], text[]); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.armor(bytea, text[], text[]) TO appuser;


--
-- Name: FUNCTION crypt(text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.crypt(text, text) TO appuser;


--
-- Name: FUNCTION dearmor(text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.dearmor(text) TO appuser;


--
-- Name: FUNCTION decrypt(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.decrypt(bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION decrypt_iv(bytea, bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.decrypt_iv(bytea, bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION digest(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.digest(bytea, text) TO appuser;


--
-- Name: FUNCTION digest(text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.digest(text, text) TO appuser;


--
-- Name: FUNCTION encrypt(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.encrypt(bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION encrypt_iv(bytea, bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.encrypt_iv(bytea, bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION gen_random_bytes(integer); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.gen_random_bytes(integer) TO appuser;


--
-- Name: FUNCTION gen_random_uuid(); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.gen_random_uuid() TO appuser;


--
-- Name: FUNCTION gen_salt(text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.gen_salt(text) TO appuser;


--
-- Name: FUNCTION gen_salt(text, integer); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.gen_salt(text, integer) TO appuser;


--
-- Name: FUNCTION hmac(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.hmac(bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION hmac(text, text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.hmac(text, text, text) TO appuser;


--
-- Name: FUNCTION pgp_armor_headers(text, OUT key text, OUT value text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_armor_headers(text, OUT key text, OUT value text) TO appuser;


--
-- Name: FUNCTION pgp_key_id(bytea); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_key_id(bytea) TO appuser;


--
-- Name: FUNCTION pgp_pub_decrypt(bytea, bytea); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_decrypt(bytea, bytea) TO appuser;


--
-- Name: FUNCTION pgp_pub_decrypt(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_decrypt(bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION pgp_pub_decrypt(bytea, bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_decrypt(bytea, bytea, text, text) TO appuser;


--
-- Name: FUNCTION pgp_pub_decrypt_bytea(bytea, bytea); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea) TO appuser;


--
-- Name: FUNCTION pgp_pub_decrypt_bytea(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION pgp_pub_decrypt_bytea(bytea, bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_decrypt_bytea(bytea, bytea, text, text) TO appuser;


--
-- Name: FUNCTION pgp_pub_encrypt(text, bytea); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_encrypt(text, bytea) TO appuser;


--
-- Name: FUNCTION pgp_pub_encrypt(text, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_encrypt(text, bytea, text) TO appuser;


--
-- Name: FUNCTION pgp_pub_encrypt_bytea(bytea, bytea); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_encrypt_bytea(bytea, bytea) TO appuser;


--
-- Name: FUNCTION pgp_pub_encrypt_bytea(bytea, bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_pub_encrypt_bytea(bytea, bytea, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_decrypt(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_decrypt(bytea, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_decrypt(bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_decrypt(bytea, text, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_decrypt_bytea(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_decrypt_bytea(bytea, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_decrypt_bytea(bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_decrypt_bytea(bytea, text, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_encrypt(text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_encrypt(text, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_encrypt(text, text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_encrypt(text, text, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_encrypt_bytea(bytea, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_encrypt_bytea(bytea, text) TO appuser;


--
-- Name: FUNCTION pgp_sym_encrypt_bytea(bytea, text, text); Type: ACL; Schema: public; Owner: postgres
--

GRANT ALL ON FUNCTION public.pgp_sym_encrypt_bytea(bytea, text, text) TO appuser;


--
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO appuser;


--
-- Name: DEFAULT PRIVILEGES FOR TYPES; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TYPES TO appuser;


--
-- Name: DEFAULT PRIVILEGES FOR FUNCTIONS; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO appuser;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: public; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO appuser;


--
-- PostgreSQL database dump complete
--

\unrestrict WfEkem3oXvRbldhLo8osxfibH9v4wVG7z30Kee1mE4dgz0vFIxkZmaTXlFsIiOG

