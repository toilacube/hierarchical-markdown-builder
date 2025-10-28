# Getting Started

This guide will help you get up and running with the system.

## Prerequisites

Before you begin, ensure you have the following installed:

- Docker 20.10 or higher
- Python 3.9 or higher
- Node.js 16 or higher
- PostgreSQL 13 or higher

## Installation Steps

Follow these steps to set up your development environment:

```mermaid
graph TD
    A[Clone Repository] --> B[Install Dependencies]
    B --> C[Configure Environment]
    C --> D[Start Database]
    D --> E[Run Migrations]
    E --> F[Start Services]
    F --> G[Verify Installation]
```

### Step 1: Clone Repository

```bash
git clone https://github.com/example/project.git
cd project
```

### Step 2: Install Dependencies

**Backend:**

```bash
cd backend
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

**Frontend:**

```bash
cd frontend
npm install
```

### Step 3: Configure Environment

Copy the example environment file and update with your settings:

```bash
cp .env.example .env
```

Required environment variables:

- `DATABASE_URL` - PostgreSQL connection string
- `REDIS_URL` - Redis connection string
- `JWT_SECRET` - Secret key for JWT tokens

### Step 4: Start Services

```bash
docker-compose up -d
```

### Step 5: Verify Installation

Navigate to `http://localhost:3000` to access the application.
