#!/usr/bin/env bash
#
# build.sh - Main orchestration script for Markdown-to-PDF Builder
#
# This script manages Docker containers for diagram rendering, validates inputs,
# and coordinates the build process by calling build.py and Pandoc.
#

set -euo pipefail

# Script directory for resolving relative paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Error handler for unexpected failures
handle_error() {
    local exit_code=$?
    echo ""
    echo "================================"
    echo "Build failed with error code: $exit_code"
    echo "================================"
    echo ""
    echo "Common troubleshooting steps:"
    echo "  1. Check that all prerequisites are installed (Docker, Pandoc, uv, XeLaTeX)"
    echo "  2. Verify Docker daemon is running: docker info"
    echo "  3. Check for port conflicts: lsof -i :8080 and lsof -i :3000"
    echo "  4. Review error messages above for specific issues"
    echo "  5. Check the README.md for detailed setup instructions"
    echo ""
    echo "For diagram rendering issues:"
    echo "  - Verify PlantUML syntax: http://www.plantuml.com/plantuml/uml/"
    echo "  - Verify Mermaid syntax: https://mermaid.js.org/intro/"
    echo ""
    exit $exit_code
}

# Set error handler (note: will be overridden by trap in main())
trap handle_error ERR

# Check if required tools are installed
check_prerequisites() {
    local missing_tools=()

    # Check for Docker
    if ! command -v docker &> /dev/null; then
        missing_tools+=("docker")
    fi

    # Check for Pandoc
    if ! command -v pandoc &> /dev/null; then
        missing_tools+=("pandoc")
    fi

    # Check for uv
    if ! command -v uv &> /dev/null; then
        missing_tools+=("uv")
    fi

    # Check for XeLaTeX
    if ! command -v xelatex &> /dev/null; then
        missing_tools+=("xelatex")
    fi

    # If any tools are missing, report and exit
    if [ ${#missing_tools[@]} -ne 0 ]; then
        echo "Error: Missing required tools:"
        for tool in "${missing_tools[@]}"; do
            echo "  - $tool"
        done
        echo ""
        echo "Installation instructions:"
        echo ""
        echo "Docker:"
        echo "  macOS: brew install --cask docker"
        echo "  Linux: https://docs.docker.com/engine/install/"
        echo ""
        echo "Pandoc:"
        echo "  macOS: brew install pandoc"
        echo "  Linux: sudo apt install pandoc (Debian/Ubuntu) or sudo dnf install pandoc (Fedora)"
        echo ""
        echo "uv (Python package manager):"
        echo "  macOS/Linux: curl -LsSf https://astral.sh/uv/install.sh | sh"
        echo ""
        echo "XeLaTeX (part of TeX Live):"
        echo "  macOS: brew install --cask mactex"
        echo "  Linux: sudo apt install texlive-xetex texlive-fonts-recommended (Debian/Ubuntu)"
        echo ""
        echo "For complete setup instructions, refer to the README.md"
        exit 1
    fi

    echo "All prerequisites are installed."
}

# Start PlantUML Docker container
start_plantuml_server() {
    echo "Starting PlantUML server..."

    # Check if Docker daemon is running
    if ! docker info &> /dev/null; then
        echo "Error: Docker daemon is not running"
        echo "Please start Docker and try again"
        exit 1
    fi

    # Check if port 8080 is already in use
    if lsof -Pi :8080 -sTCP:LISTEN -t &> /dev/null; then
        echo "Warning: Port 8080 is already in use"
        echo "Attempting to use existing service..."
    fi

    # Check if container already exists
    if docker ps -a --format '{{.Names}}' | grep -q '^plantuml-server$'; then
        echo "PlantUML container already exists. Removing old container..."
        docker rm -f plantuml-server &> /dev/null || true
    fi

    # Start PlantUML server container
    local error_output
    error_output=$(docker run -d --name plantuml-server -p 8080:8080  plantuml/plantuml-server:jetty 2>&1)
    local exit_code=$?

    if [ $exit_code -eq 0 ]; then
        echo "PlantUML server started successfully."
    else
        echo "Error: Failed to start PlantUML server"
        echo "Docker error: $error_output"
        echo ""
        echo "Possible causes:"
        echo "  - Port 8080 is already in use by another process"
        echo "  - Docker image 'plantuml/plantuml-server' is not available"
        echo "  - Insufficient Docker resources (memory, CPU)"
        echo ""
        echo "Try running: docker pull plantuml/plantuml-server"
        exit 1
    fi
}

# Start Mermaid Docker container
start_mermaid_server() {
    echo "Starting Mermaid server..."

    # Check if Docker daemon is running
    if ! docker info &> /dev/null; then
        echo "Error: Docker daemon is not running"
        echo "Please start Docker and try again"
        exit 1
    fi

    # Check if port 3000 is already in use
    if lsof -Pi :3000 -sTCP:LISTEN -t &> /dev/null; then
        echo "Warning: Port 3000 is already in use"
        echo "Attempting to use existing service..."
    fi

    # Check if container already exists
    if docker ps -a --format '{{.Names}}' | grep -q '^mermaid-server$'; then
        echo "Mermaid container already exists. Removing old container..."
        docker rm -f mermaid-server &> /dev/null || true
    fi

    # Start Mermaid server container
    local error_output
    error_output=$(docker run -d --name mermaid-server -p 3000:80 tomwright/mermaid-server:latest 2>&1)
    local exit_code=$?

    if [ $exit_code -eq 0 ]; then
        echo "Mermaid server started successfully."
    else
        echo "Error: Failed to start Mermaid server"
        echo "Docker error: $error_output"
        echo ""
        echo "Possible causes:"
        echo "  - Port 3000 is already in use by another process"
        echo "  - Docker image 'tomwright/mermaid-server:latest' is not available"
        echo "  - Insufficient Docker resources (memory, CPU)"
        echo ""
        echo "Try running: docker pull tomwright/mermaid-server:latest"
        cleanup
        exit 1
    fi
}

# Health check for Docker containers
wait_for_containers() {
    echo "Waiting for Docker containers to be ready..."

    local max_wait=60  # Maximum wait time in seconds
    local wait_interval=2  # Check interval in seconds
    local elapsed=0

    # Wait for PlantUML server
    echo -n "Checking PlantUML server... "
    while [ $elapsed -lt $max_wait ]; do
        if curl -s -o /dev/null -w "%{http_code}" http://localhost:8080 | grep -q "200\|302\|404"; then
            echo "ready!"
            break
        fi
        sleep $wait_interval
        elapsed=$((elapsed + wait_interval))
    done

    if [ $elapsed -ge $max_wait ]; then
        echo "timeout!"
        echo "Error: PlantUML server failed to start within ${max_wait} seconds"
        echo ""
        echo "Troubleshooting steps:"
        echo "  - Check if the container is running: docker ps -a"
        echo "  - Check container logs: docker logs plantuml-server"
        echo "  - Verify port 8080 is accessible: curl http://localhost:8080"
        cleanup
        exit 1
    fi

    # Wait for Mermaid server
    echo -n "Checking Mermaid server... "
    elapsed=0
    while [ $elapsed -lt $max_wait ]; do
        if curl -s -o /dev/null -w "%{http_code}" http://localhost:3000 | grep -q "200\|302\|404"; then
            echo "ready!"
            break
        fi
        sleep $wait_interval
        elapsed=$((elapsed + wait_interval))
    done

    if [ $elapsed -ge $max_wait ]; then
        echo "timeout!"
        echo "Error: Mermaid server failed to start within ${max_wait} seconds"
        echo ""
        echo "Troubleshooting steps:"
        echo "  - Check if the container is running: docker ps -a"
        echo "  - Check container logs: docker logs mermaid-server"
        echo "  - Verify port 3000 is accessible: curl http://localhost:3000"
        cleanup
        exit 1
    fi

    echo "All Docker containers are ready."
}

# Cleanup function to stop and remove Docker containers
cleanup() {
    echo "Not Cleaning up..."

    # # Stop and remove PlantUML container
    # if docker ps -a --format '{{.Names}}' | grep -q '^plantuml-server$'; then
    #     echo "Stopping PlantUML server..."
    #     docker stop plantuml-server &> /dev/null || true
    #     docker rm plantuml-server &> /dev/null || true
    # fi

    # # Stop and remove Mermaid container
    # if docker ps -a --format '{{.Names}}' | grep -q '^mermaid-server$'; then
    #     echo "Stopping Mermaid server..."
    #     docker stop mermaid-server &> /dev/null || true
    #     docker rm mermaid-server &> /dev/null || true
    # fi
}

# Main function
main() {
    echo "Markdown-to-PDF Builder"
    echo "======================="
    echo ""

    # Set up trap to ensure cleanup runs on exit (success, failure, or interrupt)
    trap cleanup EXIT INT TERM

    # Record start time
    local START_TIME
    START_TIME=$(date +%s)

    # Check prerequisites
    check_prerequisites
    echo ""

    # Parse command-line arguments
    local INPUT_DIR=""

    for arg in "$@"; do
        case $arg in
            --dir=*)
                INPUT_DIR="${arg#*=}"
                shift
                ;;
            *)
                echo "Error: Unknown argument '$arg'"
                echo "Usage: $0 --dir=<directory>"
                exit 1
                ;;
        esac
    done

    # Validate that --dir parameter was provided
    if [ -z "$INPUT_DIR" ]; then
        echo "Error: --dir parameter is required"
        echo "Usage: $0 --dir=<directory>"
        exit 1
    fi

    # Validate that the directory exists
    if [ ! -d "$INPUT_DIR" ]; then
        echo "Error: Directory '$INPUT_DIR' does not exist"
        exit 1
    fi

    # Validate that the directory is readable
    if [ ! -r "$INPUT_DIR" ]; then
        echo "Error: Directory '$INPUT_DIR' is not readable"
        exit 1
    fi

    echo "Input directory: $INPUT_DIR"
    echo ""

    # Start Docker containers
    start_plantuml_server
    start_mermaid_server
    echo ""

    # Wait for containers to be ready
    wait_for_containers
    echo ""

    # Run Python build script to aggregate markdown files
    echo "Aggregating markdown files..."
    if ! "$SCRIPT_DIR/.venv/bin/python" "$SCRIPT_DIR/build.py" "$INPUT_DIR"; then
        echo "Error: Python build script failed"
        echo "Check the error messages above for details"
        cleanup
        exit 1
    fi
    echo "Markdown aggregation completed successfully."
    echo ""

    # Determine combined markdown file name (based on directory name)
    local DIR_BASENAME
    DIR_BASENAME=$(basename "$INPUT_DIR")
    local COMBINED_MD="${DIR_BASENAME}_combined.md"
    local OUTPUT_PDF="${DIR_BASENAME}.pdf"

    # Check that the combined markdown file was created
    if [ ! -f "$COMBINED_MD" ]; then
        echo "Error: Combined markdown file not found: $COMBINED_MD"
        echo "The Python build script may have failed silently"
        cleanup
        exit 1
    fi

    # Run Pandoc to convert markdown to PDF
    echo "Converting to PDF with Pandoc..."
    if ! pandoc "$COMBINED_MD" \
        --lua-filter="$SCRIPT_DIR/diagram-generator.lua" \
        --pdf-engine=xelatex \
        --toc \
        --number-sections \
        -V geometry:margin=0.6in \
        -o "$OUTPUT_PDF"; then
        echo "Error: Pandoc conversion failed"
        echo "Check the error messages above for details"
        echo ""
        echo "Common issues:"
        echo "  - LaTeX syntax errors in markdown content"
        echo "  - Missing LaTeX packages (install texlive-xetex and related packages)"
        echo "  - Invalid diagram syntax (check PlantUML/Mermaid code blocks)"
        cleanup
        exit 1
    fi
    echo "PDF generation completed successfully."
    echo ""

    # Clean up combined markdown file
    if [ -f "$COMBINED_MD" ]; then
        rm -f "$COMBINED_MD"
    fi

    # Calculate build duration
    local END_TIME
    END_TIME=$(date +%s)
    local DURATION=$((END_TIME - START_TIME))
    local MINUTES=$((DURATION / 60))
    local SECONDS=$((DURATION % 60))

    # Display success message
    echo "================================"
    echo "Build completed successfully!"
    echo "================================"
    echo ""
    echo "Output PDF: $(pwd)/$OUTPUT_PDF"
    echo "Build time: ${MINUTES}m ${SECONDS}s"
    echo ""
    echo "You can view your PDF with:"
    echo "  open $OUTPUT_PDF    (macOS)"
    echo "  xdg-open $OUTPUT_PDF    (Linux)"
    echo ""
}

# Run main function
main "$@"
