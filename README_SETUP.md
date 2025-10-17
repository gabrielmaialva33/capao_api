# Capão do Tesouro API

Phoenix API backend for Capão do Tesouro - A gamified cultural tourism PWA.

## Tech Stack

- **Phoenix 1.8.1** - Web framework
- **Elixir 1.17.3** - Programming language
- **PostgreSQL 17 + TimescaleDB + PostGIS** - Database (on VPS 162.12.204.30:5432)
- **Guardian 2.4** - JWT authentication
- **Absinthe 1.7** - GraphQL
- **Oban 2.20** - Background job processing
- **Tesla 1.15** - HTTP client (for NVIDIA AI API)
- **Geo + GeoPostGIS** - Geospatial types

## Prerequisites

- Elixir 1.17.3 with Erlang/OTP 27 (via asdf)
- Access to TimescaleDB on VPS (162.12.204.30:5432)

## Setup

1. **Install dependencies:**
   ```bash
   mix deps.get
   ```

2. **Configure environment variables:**
   ```bash
   cp .env.example .env
   # Edit .env with your database credentials
   ```

3. **The database schema already exists on the VPS** (capao_db)
   - Schema reference: `priv/repo/schema.sql`
   - Tables: users, locations, checkins (hypertable), badges, user_badges
   - PostGIS extensions enabled
   - TimescaleDB continuous aggregates configured

## Project Structure

```
lib/
├── capao_api/
│   ├── accounts/
│   │   └── user.ex                 # User schema
│   ├── game/
│   │   ├── location.ex             # Location schema (PostGIS)
│   │   ├── checkin.ex              # Checkin schema (TimescaleDB)
│   │   ├── badge.ex                # Badge schema
│   │   └── user_badge.ex           # UserBadge junction table
│   ├── postgres_types.ex           # PostGIS type configuration
│   ├── application.ex              # OTP application
│   └── repo.ex                     # Ecto repository
├── capao_api_web/
│   ├── controllers/                # REST controllers
│   ├── endpoint.ex                 # HTTP endpoint
│   └── router.ex                   # Routes
```

## Database Connection

The API connects to the existing TimescaleDB instance on the VPS:

```elixir
# config/dev.exs
config :capao_api, CapaoApi.Repo,
  username: System.get_env("DB_USERNAME") || "postgres",
  password: System.get_env("DB_PASSWORD") || "postgres",
  hostname: System.get_env("DB_HOSTNAME") || "162.12.204.30",
  port: String.to_integer(System.get_env("DB_PORT") || "5432"),
  database: System.get_env("DB_NAME") || "capao_db"
```

## Schemas

### User (`CapaoApi.Accounts.User`)
- Firebase UID integration
- Points and level tracking
- Associations: checkins, badges

### Location (`CapaoApi.Game.Location`)
- PostGIS geometry support
- AI-enhanced fields (confidence_score, cultural_context, etc.)
- Points reward system

### Checkin (`CapaoApi.Game.Checkin`)
- TimescaleDB hypertable (partitioned by checkin_timestamp)
- Points earned tracking
- User and location associations

### Badge (`CapaoApi.Game.Badge`)
- Achievement system
- Condition types: total_checkins, total_points, etc.

### UserBadge (`CapaoApi.Game.UserBadge`)
- Junction table
- Tracks when badges are unlocked

## Next Steps

1. ✅ Project created
2. ✅ Dependencies configured
3. ✅ Database schemas created
4. ⏳ Implement Firebase proxy authentication with Guardian
5. ⏳ Create REST endpoints
6. ⏳ Implement GraphQL schema
7. ⏳ Configure Oban + NVIDIA AI integration
8. ⏳ Docker setup
9. ⏳ Deploy to VPS

## Running the Server

```bash
mix phx.server
```

Visit http://localhost:4000

## Firebase Configuration

The API will validate Firebase ID tokens and issue internal JWTs via Guardian.

Firebase Project: `capao-do-tesouro`
- Project ID: capao-do-tesouro
- App ID: 1:967389434191:web:766609f4c97616def7753a
