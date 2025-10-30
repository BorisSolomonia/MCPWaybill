#!/bin/bash
# Create distribution package for RS.ge Waybill MCP Server

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${CYAN}Creating distribution package...${NC}"
echo ""

# 1. Build the project
echo -e "${YELLOW}[1/5] Building project...${NC}"
npm run build

# 2. Create distribution directory
echo -e "${YELLOW}[2/5] Creating distribution directory...${NC}"
DIST_DIR="distribution"
if [ -d "$DIST_DIR" ]; then
    rm -rf "$DIST_DIR"
fi
mkdir -p "$DIST_DIR"

# 3. Copy necessary files
echo -e "${YELLOW}[3/5] Copying files...${NC}"

# Directories
cp -r dist "$DIST_DIR/"
echo -e "  ${GREEN}✓ Copied dist/${NC}"

cp -r config "$DIST_DIR/"
echo -e "  ${GREEN}✓ Copied config/${NC}"

cp -r docs "$DIST_DIR/"
echo -e "  ${GREEN}✓ Copied docs/${NC}"

# Files
for file in Dockerfile docker-compose.yml .dockerignore .env.example package.json package-lock.json README.md install.ps1 install.sh INSTALL_GUIDE.md; do
    if [ -f "$file" ]; then
        cp "$file" "$DIST_DIR/"
        echo -e "  ${GREEN}✓ Copied $file${NC}"
    fi
done

# Make install scripts executable
chmod +x "$DIST_DIR/install.sh"

# 4. Create README for distribution
echo -e "${YELLOW}[4/5] Creating distribution README...${NC}"

cat > "$DIST_DIR/README_FIRST.txt" << 'EOF'
# RS.ge Waybill MCP Server - Distribution Package

## Quick Installation (2 Steps)

### Step 1: Extract this folder
Extract all files to your desired location (e.g., ~/MCPWaybill)

### Step 2: Run installer

**Windows:**
```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

**Mac/Linux:**
```bash
chmod +x install.sh
./install.sh
```

## What Gets Installed

The installer will automatically:
1. Install Docker Desktop (if not present)
2. Install Claude Desktop (if not present)
3. Ask for your RS.ge credentials
4. Build and start the MCP server in Docker
5. Configure Claude Desktop to use the server

## After Installation

1. Restart Claude Desktop (completely quit and reopen)
2. Test in Claude: "Show me waybills from yesterday"

## Documentation

- **INSTALL_GUIDE.md** - Detailed installation instructions
- **README.md** - Project overview and usage
- **docs/** - Complete documentation

## Support

For issues or questions, see the troubleshooting section in INSTALL_GUIDE.md

---

**Package Version:** 2.0.0
**Build Date:** $(date +%Y-%m-%d)
EOF

# 5. Create ZIP file
echo -e "${YELLOW}[5/5] Creating ZIP archive...${NC}"

ZIP_NAME="rs-waybill-mcp-distribution.zip"
if [ -f "$ZIP_NAME" ]; then
    rm "$ZIP_NAME"
fi

cd "$DIST_DIR"
zip -r "../$ZIP_NAME" . -q
cd ..

echo ""
echo -e "${GREEN}✓ Distribution package created successfully!${NC}"
echo ""
echo -e "${CYAN}Package: $ZIP_NAME${NC}"
echo -e "${CYAN}Size: $(du -h "$ZIP_NAME" | cut -f1)${NC}"
echo ""
echo -e "${YELLOW}To distribute:${NC}"
echo "1. Share the ZIP file with users"
echo "2. Users extract and run install.ps1 (Windows) or install.sh (Mac/Linux)"
echo "3. That's it!"
echo ""

# Cleanup
rm -rf "$DIST_DIR"
