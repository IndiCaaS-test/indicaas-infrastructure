# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Repository Context

This is the **infrastructure repository** for IndiCaaS - a hybrid compliance operating system for Indian enterprises. This repository is part of a larger monorepo structure located in the parent directory.

**Parent Monorepo Structure:**
- `apps/` - Frontend applications (web-dashboard, extension, desktop-agent)
- `services/` - Backend services (core-api in Go, logic-engine in Python)
- `packages/` - Shared TypeScript packages
- `infra/` - **This repository** - Infrastructure and database definitions
- `docs/` - Project documentation

## Database Architecture

### Core Schema Components

The database uses **PostgreSQL 15 with PostGIS** extension for geolocation support. All tables live in the `indicaas` schema.

**Primary Tables:**
- `tenants` - Multi-tenant company data (PAN, GSTIN, STPI registration)
- `compliance_batches` - Tracks compliance filing batches (SOFTEX, GSTR1, EUDR)
- `invoices` - Export invoices with shipping and reconciliation data
- `geo_polygons` - Farm/plot geolocation data for EUDR compliance (uses PostGIS GEOMETRY)
- `signing_requests` - JWT-based signing requests for Directors

**Key Patterns:**
- All primary keys use `UUID` (via `uuid_generate_v4()`)
- Money/financial values ALWAYS use `NUMERIC(15, 2)` - never FLOAT
- Timestamps use `TIMESTAMP WITH TIME ZONE`
- Automatic `updated_at` triggers on all tables
- Foreign keys cascade appropriately (mostly CASCADE on tenant_id)
- JSONB fields for flexible metadata (`settings`, `payload`, `validation_errors`)

### Data Validation

The schema includes extensive CHECK constraints:
- PAN validation: `^[A-Z]{5}[0-9]{4}[A-Z]{1}$`
- Email validation
- Currency codes: 3-letter ISO 4217
- Country codes: 2-letter ISO 3166-1 alpha-2
- Status enums enforced via CHECK constraints

## Development Commands

### Docker Services

**Start infrastructure services:**
```powershell
# From parent directory
docker-compose up -d

# With management tools (PgAdmin, Redis Commander)
docker-compose --profile tools up -d
```

**Stop services:**
```powershell
docker-compose down
```

**View logs:**
```powershell
docker-compose logs -f postgres
docker-compose logs -f redis
```

### Database Management

**Direct PostgreSQL connection:**
```powershell
# Connect to development database
docker exec -it indicaas-postgres psql -U indicaas -d indicaas_dev

# Execute SQL file
docker exec -i indicaas-postgres psql -U indicaas -d indicaas_dev < infra/db/init.sql
```

**Database credentials (development only):**
- Host: `localhost:5432`
- Database: `indicaas_dev`
- User: `indicaas`
- Password: `dev_password_change_in_prod`

### Migrations

Migration files follow the pattern: `XXX_migration_name.{up|down}.sql`

**Current migrations:**
- `001_initial_schema.up.sql` - Creates all core tables, indexes, and triggers
- `001_initial_schema.down.sql` - Rollback script

**Running migrations:**
Migrations are currently manual. To apply:
```powershell
# From infra directory
docker exec -i indicaas-postgres psql -U indicaas -d indicaas_dev < db/migrations/001_initial_schema.up.sql
```

**Seed test data:**
```powershell
docker exec -i indicaas-postgres psql -U indicaas -d indicaas_dev < db/seed.sql
```

The seed data includes:
- 1 test tenant (TechCorp India Pvt Ltd)
- 1 SOFTEX compliance batch
- 5 sample invoices (multi-currency)
- 1 coffee plantation geo-polygon (for EUDR testing)

### PgAdmin Access

When running with `--profile tools`:
- URL: http://localhost:5050
- Email: dev@indicaas.local
- Password: admin

### Redis Access

**Redis Commander** (with `--profile tools`):
- URL: http://localhost:8081

**Direct Redis CLI:**
```powershell
docker exec -it indicaas-redis redis-cli -a dev_redis_password
```

## Monorepo Integration

### pnpm Workspace Commands

**From parent directory:**
```powershell
# Install all dependencies
pnpm install

# Start infrastructure
pnpm docker:up

# Run database migrations (when core-api is implemented)
pnpm db:migrate

# Seed database
pnpm db:seed

# Start all development services
pnpm dev
```

## Working with Database Schema

### Adding New Tables

1. Create a new migration file: `002_description.up.sql` and `002_description.down.sql`
2. Follow existing patterns:
   - Use UUID primary keys
   - Include `created_at` and `updated_at` timestamps
   - Add `update_updated_at_column()` trigger
   - Create appropriate indexes
   - Use CHECK constraints for validation
   - Add foreign keys with appropriate CASCADE rules
3. For money: Always use `NUMERIC(15, 2)`
4. For enums: Use VARCHAR with CHECK constraint
5. Test both up and down migrations

### PostGIS Geolocation

For EUDR compliance features, the `geo_polygons` table uses PostGIS:
- SRID 4326 (WGS 84 coordinate system)
- GIST index on geometry column for spatial queries
- Area calculated in hectares

**Example spatial query:**
```sql
SELECT plot_name, ST_AsGeoJSON(geom) 
FROM indicaas.geo_polygons 
WHERE ST_Intersects(geom, ST_MakeEnvelope(75.7, 13.3, 75.8, 13.4, 4326));
```

## Database Schema Philosophy

**Multi-tenancy:** All data is isolated by `tenant_id` with CASCADE deletes

**Audit Trail:** Every table includes `created_at` and `updated_at` for compliance tracking

**Flexible Metadata:** JSONB fields allow schema evolution without migrations for:
- Tenant settings (GSP credentials, notification preferences)
- Batch validation errors
- Compliance payloads (XML/JSON for government portals)

**Status Tracking:** Compliance batches flow through states:
`PENDING → VALIDATING → VALIDATED → READY_FOR_SIGNING → SIGNED → FILING → COMPLETED/FAILED`

**Bank Reconciliation:** Invoices track FIRC (Foreign Inward Remittance Certificate) data for matching payments to exports

## Security Considerations

- **Never commit credentials** - All secrets use environment variables
- **No password storage** - Government portal credentials are never persisted
- **JWT-signed deep links** - Signing requests use cryptographically verified tokens
- Database uses field-level encryption (via application layer, not implemented yet)

## Tech Stack

- **Database:** PostgreSQL 15 with PostGIS extension
- **Cache:** Redis 7 (with persistence enabled)
- **Container orchestration:** Docker Compose
- **Schema language:** SQL (no ORM at database definition level)
- **Migration tool:** TBD (likely golang-migrate when core-api is built)

## Current Project Phase

**Status:** Phase 1 - Database schema and infrastructure setup complete

**Next Steps:**
1. Build Go core-api service with migration runner
2. Implement Python logic-engine for SOFTEX validation
3. Create Next.js dashboard for batch management
4. Build Chrome extension for portal automation

## Additional Resources

- Main README: `../README.md`
- Docker Compose config: `../docker-compose.yml`
- Parent package.json: `../package.json`
