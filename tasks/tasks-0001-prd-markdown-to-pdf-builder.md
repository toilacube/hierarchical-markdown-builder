# Task List: Markdown-to-PDF Builder

Generated from: [0001-prd-markdown-to-pdf-builder.md](0001-prd-markdown-to-pdf-builder.md)

## Relevant Files

- `build.sh` - Main bash orchestration script that manages Docker containers (PlantUML on port 8080, Mermaid on port 3000), validates inputs, and coordinates the build process
- `build.py` - Python script that handles recursive directory scanning, header level adjustment, and content aggregation (cleanup logic removed to allow bash script to handle it)
- `diagram-generator.lua` - Pandoc Lua filter that intercepts PlantUML and Mermaid code blocks, calls Docker servers for rendering (PlantUML via POST to /plantuml/png/, Mermaid via POST to /generate?type=png), and converts them to embedded images
- `pyproject.toml` - Python project configuration defining dependencies and package metadata for uv
- `README.md` - User-facing documentation with installation instructions, prerequisites, and usage examples
- `.gitignore` - Git ignore patterns for .venv/, temporary files, and build artifacts
- `sample-docs/` - Test documentation directory with example markdown files and diagrams for validation (contains PlantUML and Mermaid examples)

### Notes

- This project uses `uv` for Python package management instead of pip/venv
- Docker is required for running PlantUML and Mermaid rendering servers
- Pandoc 2.x+ and XeLaTeX must be installed on the system
- All Python code should be executed using `.venv/bin/python` to ensure dependency isolation

## Tasks

- [x] 1.0 Set up project structure and Python environment configuration
  - [x] 1.1 Create `pyproject.toml` with project metadata (name, version, requires-python >= 3.9)
  - [x] 1.2 Add Python dependencies to `pyproject.toml` (requests library for HTTP calls if needed)
  - [x] 1.3 Create `.gitignore` with entries for `.venv/`, `*.pdf`, `*_combined.md`, `__pycache__/`, and `.DS_Store`
  - [x] 1.4 Initialize uv virtual environment by running `uv venv` to create `.venv/`
  - [x] 1.5 Verify environment setup by running `uv sync` to install dependencies
- [x] 2.0 Implement core Python build script (build.py) with directory scanning and content aggregation
  - [x] 2.1 Create `build.py` skeleton with main function and command-line argument parsing (expects directory path as first argument)
  - [x] 2.2 Implement recursive directory scanning function that walks directory tree and collects all `.md` files in alphabetical order
  - [x] 2.3 Implement header level adjustment logic that tracks directory depth and increments header levels (# becomes ##, ## becomes ###, etc.) accordingly
  - [x] 2.4 Implement directory-to-header conversion that creates header lines from directory names based on depth level
  - [x] 2.5 Implement content aggregation function that combines adjusted markdown content into a single temporary file (`{dirname}_combined.md`)
  - [x] 2.6 Add error handling for missing/invalid directory paths with clear error messages
  - [x] 2.7 Add error handling for directories with no `.md` files found
  - [x] 2.8 Implement dynamic output filename generation based on source directory name
  - [x] 2.9 Add cleanup logic to remove temporary combined markdown file after build completes or fails
  - [x] 2.10 Add verbose logging to show progress (files found, aggregating content, etc.)
- [x] 3.0 Create Pandoc Lua filter for diagram rendering (PlantUML and Mermaid)
  - [x] 3.1 Create `diagram-generator.lua` file with Pandoc filter skeleton structure
  - [x] 3.2 Implement code block detection logic to identify blocks with `plantuml` language identifier
  - [x] 3.3 Implement PlantUML HTTP API call to `http://localhost:8080/plantuml/png/` with diagram code as request body
  - [x] 3.4 Implement image download and temporary file storage for PlantUML rendered diagrams
  - [x] 3.5 Implement code block replacement logic that converts PlantUML code blocks to Pandoc image elements
  - [x] 3.6 Implement code block detection logic to identify blocks with `mermaid` language identifier
  - [x] 3.7 Implement Mermaid HTTP API call to Mermaid server endpoint with diagram code as request body
  - [x] 3.8 Implement image download and temporary file storage for Mermaid rendered diagrams
  - [x] 3.9 Implement code block replacement logic that converts Mermaid code blocks to Pandoc image elements
  - [x] 3.10 Add error handling for HTTP request failures (server unavailable, timeout, invalid response)
  - [x] 3.11 Add error handling for invalid diagram syntax with clear error messages indicating which diagram failed
  - [x] 3.12 Add cleanup logic for temporary diagram image files
- [x] 4.0 Implement bash orchestration script (build.sh) with Docker container management
  - [x] 4.1 Create `build.sh` file with bash shebang and basic script structure
  - [x] 4.2 Implement CLI argument parsing to extract `--dir` parameter value
  - [x] 4.3 Add validation to ensure `--dir` parameter is provided and points to valid directory
  - [x] 4.4 Add prerequisite checks for required tools: Docker, Pandoc, uv, XeLaTeX (with clear error messages if missing)
  - [x] 4.5 Implement Docker container startup for PlantUML server (`docker run -d --name plantuml-server -p 8080:8080 plantuml/plantuml-server`)
  - [x] 4.6 Implement Docker container startup for Mermaid server (appropriate docker run command with port mapping)
  - [x] 4.7 Implement health check logic that waits for both Docker containers to be ready (retry with timeout)
  - [x] 4.8 Add error handling for Docker container startup failures with clear error messages
  - [x] 4.9 Implement Python build script invocation using `.venv/bin/python build.py <dir>` with error propagation
  - [x] 4.10 Implement Pandoc invocation with appropriate flags: `--lua-filter=diagram-generator.lua`, `--pdf-engine=xelatex`, `--toc`, `--number-sections`, `-o output.pdf`
  - [x] 4.11 Implement cleanup function that stops and removes Docker containers (`docker stop` and `docker rm`)
  - [x] 4.12 Add trap handler to ensure cleanup runs even if script fails or is interrupted (trap cleanup EXIT)
  - [x] 4.13 Add success message displaying output PDF location and build completion time
  - [x] 4.14 Add failure messages with actionable next steps for common error scenarios
- [ ] 5.0 Add documentation, testing, and validation
  - [x] 5.1 Create `README.md` with project overview and problem statement
  - [x] 5.2 Add installation instructions to README covering prerequisite installation (Docker, Pandoc, LaTeX, uv)
  - [x] 5.3 Add setup instructions for creating virtual environment (`uv venv` and `uv sync`)
  - [x] 5.4 Add usage examples showing basic command execution (`./build.sh --dir=./my-docs`)
  - [x] 5.5 Document expected directory structure and file organization recommendations (numbered prefixes)
  - [x] 5.6 Document supported diagram types (PlantUML and Mermaid) with syntax examples
  - [x] 5.7 Create sample test documentation directory with example markdown files and diagrams for validation
  - [x] 5.8 Test complete build workflow with sample documentation to verify PDF generation
  - [ ] 5.9 Validate PlantUML diagram rendering by checking rendered diagrams appear correctly in output PDF
  - [ ] 5.10 Validate Mermaid diagram rendering by checking rendered diagrams appear correctly in output PDF
  - [ ] 5.11 Test error handling by attempting builds with missing directory, no markdown files, and invalid diagram syntax
  - [ ] 5.12 Verify build reproducibility by comparing PDFs generated from same source on different machines (if available)
  - [ ] 5.13 Measure and document build time for sample documentation to verify < 2 minute target
  - [ ] 5.14 Add troubleshooting section to README covering common issues (Docker not running, missing LaTeX packages, etc.)
