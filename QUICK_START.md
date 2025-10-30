# RS.ge Waybill MCP Server - Quick Start Guide

## For End Users (Simple Installation)

### Step 1: Download
Download and extract `rs-waybill-mcp-distribution.zip` to your computer.

### Step 2: Run Installer

**Windows:**
```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

**Mac/Linux:**
```bash
chmod +x install.sh
./install.sh
```

**That's all!** The script will:
- Install Docker (if needed)
- Install Claude Desktop (if needed)
- Ask for your RS.ge credentials
- Configure everything automatically

**Time:** 5-10 minutes

---

## After Installation

1. **Restart Claude Desktop** (quit completely and reopen)

2. **Test it:**
   ```
   Show me waybills from yesterday
   ```

3. **Try more queries:**
   ```
   Show me waybills from October 19-21, 2025
   Find company name for TIN 123456789
   Show me error code explanations
   ```

---

## Common Management Commands

```bash
# View logs
docker logs rs-waybill-mcp -f

# Stop server
docker-compose down

# Start server
docker-compose up -d

# Restart server
docker-compose restart
```

---

## Troubleshooting

### Server not showing in Claude?

1. Check container is running:
   ```bash
   docker ps
   ```

2. Restart Claude Desktop completely

3. Check logs:
   ```bash
   docker logs rs-waybill-mcp
   ```

### Authentication errors?

1. Check `.env` file has correct credentials
2. Restart container:
   ```bash
   docker-compose restart
   ```

---

## For Developers

### Local Development (Without Docker)

```bash
# Install dependencies
npm install

# Create .env file
cp .env.example .env
# Edit .env with credentials

# Build
npm run build

# Run
npm run dev
```

### Docker Development

```bash
# Build Docker image
npm run docker:build

# Start container
npm run docker:up

# View logs
npm run docker:logs

# Stop container
npm run docker:down

# Rebuild from scratch
npm run docker:rebuild
```

### Create Distribution Package

```bash
# Build and package for distribution
npm run distribution

# This creates: rs-waybill-mcp-distribution.zip
```

---

## Key Files

| File | Purpose |
|------|---------|
| `install.ps1` / `install.sh` | Automated installation scripts |
| `.env` | RS.ge credentials (create from .env.example) |
| `Dockerfile` | Docker container definition |
| `docker-compose.yml` | Docker orchestration |
| `dist/index.js` | Compiled MCP server |
| `INSTALL_GUIDE.md` | Detailed installation instructions |

---

## Support

- **Full guide:** [INSTALL_GUIDE.md](INSTALL_GUIDE.md)
- **Documentation:** [docs/](docs/)
- **Troubleshooting:** See INSTALL_GUIDE.md section

---

**Version:** 2.0.0
**Installation Method:** Automated 2-step process
**Container Technology:** Docker with docker-compose
