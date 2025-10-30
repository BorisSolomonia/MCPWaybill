#!/bin/bash
# RS.ge Waybill MCP Server - Automated Installation Script for Mac/Linux
# This script automatically installs Docker, Claude Desktop, and configures the MCP server

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${CYAN}========================================"
echo "RS.ge Waybill MCP Server Installer"
echo -e "========================================${NC}"
echo ""

# Detect OS
OS="$(uname -s)"
case "${OS}" in
    Linux*)     MACHINE=Linux;;
    Darwin*)    MACHINE=Mac;;
    *)          MACHINE="UNKNOWN:${OS}"
esac

echo -e "${YELLOW}Detected OS: ${MACHINE}${NC}"
echo ""

# Function to install Docker on Mac
install_docker_mac() {
    echo -e "${YELLOW}[1/6] Checking Docker installation...${NC}"

    if command -v docker &> /dev/null; then
        echo -e "${GREEN}✓ Docker is already installed${NC}"
        return
    fi

    echo -e "${YELLOW}✗ Docker not found. Installing Docker Desktop...${NC}"

    if command -v brew &> /dev/null; then
        echo "  Installing via Homebrew..."
        brew install --cask docker
    else
        echo "  Homebrew not found. Downloading Docker Desktop..."
        curl -o ~/Downloads/Docker.dmg https://desktop.docker.com/mac/main/arm64/Docker.dmg
        echo "  Please install Docker Desktop from ~/Downloads/Docker.dmg"
        echo "  After installation, run this script again."
        exit 1
    fi

    echo -e "${GREEN}✓ Docker Desktop installed${NC}"
}

# Function to install Docker on Linux
install_docker_linux() {
    echo -e "${YELLOW}[1/6] Checking Docker installation...${NC}"

    if command -v docker &> /dev/null; then
        echo -e "${GREEN}✓ Docker is already installed${NC}"
        return
    fi

    echo -e "${YELLOW}✗ Docker not found. Installing Docker...${NC}"

    # Install Docker using official script
    curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
    sudo sh /tmp/get-docker.sh

    # Add current user to docker group
    sudo usermod -aG docker $USER

    # Install docker-compose
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose

    echo -e "${GREEN}✓ Docker installed${NC}"
    echo -e "${YELLOW}  NOTE: You need to log out and back in for Docker permissions to take effect${NC}"
    echo -e "${YELLOW}  After re-login, run this script again.${NC}"
    exit 0
}

# Function to install Claude Desktop on Mac
install_claude_mac() {
    echo -e "${YELLOW}[2/6] Checking Claude Desktop installation...${NC}"

    if [ -d "/Applications/Claude.app" ]; then
        echo -e "${GREEN}✓ Claude Desktop is already installed${NC}"
        return
    fi

    echo -e "${YELLOW}✗ Claude Desktop not found. Installing...${NC}"

    # Download Claude Desktop
    curl -L -o ~/Downloads/Claude.dmg "https://storage.googleapis.com/osprey-downloads-c02f6a0d-347c-492b-a752-3e0651722e97/nest-mac-arm/Claude-arm64.dmg"

    echo "  Please install Claude Desktop from ~/Downloads/Claude.dmg"
    echo "  Drag Claude to Applications folder, then run this script again."
    exit 1
}

# Function to install Claude Desktop on Linux
install_claude_linux() {
    echo -e "${YELLOW}[2/6] Checking Claude Desktop installation...${NC}"

    if command -v claude &> /dev/null; then
        echo -e "${GREEN}✓ Claude Desktop is already installed${NC}"
        return
    fi

    echo -e "${YELLOW}✗ Claude Desktop not found.${NC}"
    echo "  Please download and install Claude Desktop from: https://claude.ai/download"
    echo "  After installation, run this script again."
    exit 1
}

# Function to get credentials
get_credentials() {
    echo -e "${YELLOW}[3/6] Configuring credentials...${NC}"
    echo ""
    echo -e "${CYAN}Enter RS.ge credentials:${NC}"

    if [ -z "$RS_SERVICE_USER" ]; then
        read -p "  Service User (format: TIN:UserID, e.g., 1234567890:0100701235): " RS_SERVICE_USER
    fi

    if [ -z "$RS_SERVICE_PASSWORD" ]; then
        read -sp "  Service Password: " RS_SERVICE_PASSWORD
        echo ""
    fi

    echo -e "${GREEN}✓ Credentials configured${NC}"
}

# Function to create .env file
create_env_file() {
    echo -e "${YELLOW}[4/6] Creating configuration files...${NC}"

    cat > .env << EOF
RS_SERVICE_USER=$RS_SERVICE_USER
RS_SERVICE_PASSWORD=$RS_SERVICE_PASSWORD
LOG_LEVEL=info
NODE_ENV=production
EOF

    chmod 600 .env
    echo -e "${GREEN}✓ .env file created${NC}"
}

# Function to build and start Docker container
start_docker_container() {
    echo -e "${YELLOW}[5/6] Building and starting Docker container...${NC}"

    # Check if Docker is running
    if ! docker ps &> /dev/null; then
        echo "  Starting Docker..."
        if [ "$MACHINE" = "Mac" ]; then
            open -a Docker
        else
            sudo systemctl start docker
        fi

        echo "  Waiting for Docker to start..."
        local max_wait=60
        local waited=0
        while [ $waited -lt $max_wait ]; do
            if docker ps &> /dev/null; then
                break
            fi
            sleep 5
            waited=$((waited + 5))
            echo "    Still waiting... ($waited seconds)"
        done

        if ! docker ps &> /dev/null; then
            echo -e "${RED}✗ Docker failed to start. Please start Docker manually and run this script again.${NC}"
            exit 1
        fi
    fi

    echo "  Building Docker image..."
    docker-compose build --quiet

    echo "  Starting container..."
    docker-compose up -d

    echo -e "${GREEN}✓ Docker container is running${NC}"
}

# Function to configure Claude Desktop
configure_claude_desktop() {
    echo -e "${YELLOW}[6/6] Configuring Claude Desktop...${NC}"

    if [ "$MACHINE" = "Mac" ]; then
        CLAUDE_CONFIG_DIR="$HOME/Library/Application Support/Claude"
    else
        CLAUDE_CONFIG_DIR="$HOME/.config/Claude"
    fi

    CLAUDE_CONFIG_PATH="$CLAUDE_CONFIG_DIR/claude_desktop_config.json"

    # Create directory if it doesn't exist
    mkdir -p "$CLAUDE_CONFIG_DIR"

    # Create config
    cat > "$CLAUDE_CONFIG_PATH" << 'EOF'
{
  "mcpServers": {
    "rs-waybill": {
      "command": "docker",
      "args": [
        "exec",
        "-i",
        "rs-waybill-mcp",
        "node",
        "dist/index.js"
      ]
    }
  }
}
EOF

    echo -e "${GREEN}✓ Claude Desktop configured${NC}"
}

# Function to test installation
test_installation() {
    echo ""
    echo -e "${CYAN}========================================"
    echo "Testing Installation"
    echo -e "========================================${NC}"
    echo ""

    echo -e "${YELLOW}Checking Docker container status...${NC}"
    CONTAINER_STATUS=$(docker ps --filter "name=rs-waybill-mcp" --format "{{.Status}}")

    if [[ "$CONTAINER_STATUS" == *"Up"* ]]; then
        echo -e "${GREEN}✓ Container is running: $CONTAINER_STATUS${NC}"
    else
        echo -e "${RED}✗ Container is not running properly${NC}"
        docker logs rs-waybill-mcp --tail 20
    fi
}

# Main installation flow
main() {
    echo "Starting installation process..."
    echo ""

    # Install based on OS
    if [ "$MACHINE" = "Mac" ]; then
        install_docker_mac
        install_claude_mac
    elif [ "$MACHINE" = "Linux" ]; then
        install_docker_linux
        install_claude_linux
    else
        echo -e "${RED}✗ Unsupported operating system: ${MACHINE}${NC}"
        exit 1
    fi

    get_credentials
    create_env_file
    start_docker_container
    configure_claude_desktop
    test_installation

    echo ""
    echo -e "${GREEN}========================================"
    echo "Installation Complete! ✓"
    echo -e "========================================${NC}"
    echo ""
    echo -e "${CYAN}Next steps:${NC}"
    echo "1. Restart Claude Desktop (completely quit and reopen)"
    echo "2. In Claude, ask: 'What tools do you have available?'"
    echo "3. Try a query: 'Show me waybills from yesterday'"
    echo ""
    echo -e "${CYAN}Useful commands:${NC}"
    echo "  View logs:        docker logs rs-waybill-mcp -f"
    echo "  Stop server:      docker-compose down"
    echo "  Start server:     docker-compose up -d"
    echo "  Restart server:   docker-compose restart"
    echo ""
}

# Run main installation
main
