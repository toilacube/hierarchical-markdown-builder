# Product Requirements Document: Markdown-to-PDF Builder

**Project Name:** Markdown-to-PDF Builder
**Version:** 1.0
**Date:** October 28, 2025
**Author:** toilacube
**Target Audience:** Developers and small development teams (2-10 people)

---

## 1. Introduction/Overview

The **Markdown-to-PDF Builder** is a command-line interface (CLI) tool designed to solve the challenge of managing and distributing technical documentation. Developers and technical writers often maintain documentation as multiple small Markdown files for easier organization and version control, but need to compile these into a single, professional PDF document for sharing with stakeholders or team members.

This tool automates the entire process of compiling a collection of Markdown files from a directory structure into a single, professional PDF document, complete with rendered PlantUML and Mermaid diagrams. The system uses self-hosted diagram rendering servers via Docker to ensure privacy, offline capability, and consistency across all environments.

**Problem Statement:**
- Manual concatenation of multiple Markdown files is time-consuming and error-prone
- Converting diagrams (PlantUML, Mermaid) to images for PDF inclusion requires manual steps
- Maintaining consistent formatting and structure across team members is difficult
- Sharing documentation with non-technical stakeholders requires a polished, single-file format

**Solution:**
A single-command CLI tool that automatically processes a directory tree of Markdown files, renders all diagrams, and produces a professionally formatted PDF with table of contents and proper section numbering.

---

## 2. Goals

1. **Automation**: Eliminate all manual steps in file concatenation, format conversion, and diagram rendering
2. **Speed**: Reduce documentation compilation time from 30+ minutes (manual process) to under 2 minutes
3. **Consistency**: Ensure all team members produce identical PDF output regardless of their local environment
4. **Adoption**: Enable developers and small teams to easily integrate this tool into their documentation workflow
5. **Structured Organization**: Automatically map directory structure to PDF document structure (headers/sections)
6. **Diagram Support**: Seamlessly render PlantUML and Mermaid diagrams with high quality
7. **Independence**: Use self-hosted services (Docker) to avoid dependency on external APIs or internet connectivity

---

## 3. User Stories

### Primary User Stories

**US-1: As a technical writer**
I want to organize my documentation into multiple small Markdown files in a logical directory structure
So that I can easily maintain, update, and version control each section independently

**Acceptance Criteria:**
- The tool must scan directories recursively
- Directory structure must map to PDF section hierarchy
- Files must be processed in alphabetical order
- No manual file ordering or concatenation required

---

**US-2: As a developer**
I want to generate PDF documentation from my project's Markdown files with a single command
So that I can quickly share professional documentation with non-technical stakeholders

**Acceptance Criteria:**
- Single command execution (e.g., `./build.sh --dir=./my-docs`)
- Output is a complete, professionally formatted PDF
- Diagrams are rendered automatically
- PDF includes table of contents and section numbers
- Build completes in under 2 minutes for typical documentation

---

## 4. Functional Requirements

### FR-1: Command-Line Interface
The system must provide a CLI tool (`build.sh`) that accepts a `--dir` parameter to specify the source directory containing Markdown files.

**Example:** `./build.sh --dir=./my-project-docs`

---

### FR-2: Recursive Directory Scanning
The system must automatically scan the specified directory and all subdirectories for `.md` files. Files and folders must be processed in **alphabetical order** to ensure consistent output.

---

### FR-3: Automatic Header Level Adjustment
The system must automatically adjust Markdown header levels based on directory depth:
- Top-level directory name becomes H1
- Subdirectory names become H2, H3, etc.
- Headers within `.md` files are incremented accordingly to maintain proper hierarchy

**Example:**
```
/docs/
  /introduction/
    overview.md (contains ## Overview)
  /architecture/
    design.md (contains ## Design)
```
Results in:
```
# docs
## introduction
### Overview (adjusted from H2)
## architecture
### Design (adjusted from H2)
```

---

### FR-4: Content Aggregation
The system must aggregate all Markdown file contents into a single temporary combined file while maintaining the scanned order and adjusted header levels.

---

### FR-5: PlantUML Diagram Rendering
The system must:
1. Detect code blocks marked with the `plantuml` language identifier
2. Extract the PlantUML code
3. Send the code to a self-hosted PlantUML server (Docker container) via HTTP API
4. Receive the rendered image (PNG/SVG)
5. Replace the code block with the embedded image in the final PDF

**Error Handling:** If the PlantUML server is unavailable or returns an error, the build must fail with a clear error message indicating which diagram failed and why.

---

### FR-6: Mermaid Diagram Rendering
The system must:
1. Detect code blocks marked with the `mermaid` language identifier
2. Extract the Mermaid code
3. Send the code to a self-hosted Mermaid server (Docker container) via HTTP API
4. Receive the rendered image (PNG/SVG)
5. Replace the code block with the embedded image in the final PDF

**Error Handling:** If the Mermaid server is unavailable or returns an error, the build must fail with a clear error message indicating which diagram failed and why.

---

### FR-7: PDF Generation with Professional Formatting
The system must generate a PDF that includes:
- **Automated Table of Contents** (clickable links)
- **Numbered sections** based on header hierarchy
- **Full Unicode (UTF-8) support** for international characters
- **Proper page breaks** and formatting
- **Embedded images** (diagrams and any existing images in Markdown)

PDF engine: **XeLaTeX** (via Pandoc)

---

### FR-8: Automated Docker Container Management
The `build.sh` script must:
1. **Start** PlantUML and Mermaid Docker containers before building
2. Wait for containers to be ready (health check)
3. **Stop and remove** containers after build completion to free system resources

**Error Handling:** If Docker is not installed or containers fail to start, the build must fail with a clear error message instructing the user to install Docker or check Docker status.

---

### FR-9: Dynamic Output Filename
The system must automatically name the output PDF based on the source directory name.

**Example:** Building `./my-project-docs` produces `my-project-docs.pdf`

---

### FR-10: Reproducible Python Environment (via `uv`)
The project must:
1. Define all Python dependencies in a `pyproject.toml` file
2. Use `uv` for package management to ensure fast, consistent installs
3. Create an isolated virtual environment (`.venv`) that contains all required packages
4. Allow any user to recreate the exact same environment with `uv sync`

---

### FR-11: Build Script Python Environment Isolation
The `build.sh` script must automatically use the Python interpreter from `.venv` (e.g., `./.venv/bin/python build.py`) rather than the system Python, ensuring the build uses the correct dependencies.

---

### FR-12: Error Handling and Build Failure
The system must implement **fail-fast** error handling:

**Build must fail and display clear error messages when:**
- Required tools are missing (Pandoc, Docker, uv, LaTeX)
- Specified `--dir` does not exist or contains no `.md` files
- Docker containers fail to start
- Diagram rendering fails (invalid syntax, server error)
- Pandoc conversion fails
- Invalid Markdown syntax prevents conversion

**Error Message Requirements:**
- Clearly state what went wrong
- Indicate which file or diagram caused the error (if applicable)
- Provide actionable next steps for the user

**When build fails:**
- Stop execution immediately (do not produce partial output)
- Clean up any temporary files
- Stop and remove Docker containers
- Exit with non-zero status code

---

## 5. Non-Goals (Out of Scope)

The following features are explicitly **out of scope** for version 1.0:

1. **Graphical User Interface (GUI)** - This is a CLI-only tool
2. **Real-time live preview** - No watch mode or auto-rebuild on file changes
3. **Advanced PDF styling and custom templates** - Uses default Pandoc/LaTeX styling
4. **Export to other formats** (HTML, DOCX, EPUB) - PDF only
5. **Support for other diagram types** (GraphViz, D2, etc.) - Only PlantUML and Mermaid
6. **Incremental builds** - Always rebuilds the entire document
7. **Interactive diagram editing** - Diagrams must be edited in source Markdown files
8. **Cloud storage integration** - Local file system only
9. **CI/CD pipeline integration** - Users must integrate themselves if desired
10. **Custom Lua filter configuration** - Uses provided filter as-is

---

## 6. Design Considerations

### Project Structure
```
/document-workspace/
├── build.sh                 # Main build script
├── build.py                 # Python script handling logic
├── diagram-generator.lua    # Lua filter for Pandoc
├── pyproject.toml           # Python dependencies (uv)
├── README.md                # User documentation
├── .gitignore               # Contains .venv/, temp files, etc.
│
├── /my-project-1/           # Document project 1
│   ├── /chapter-1/
│   │   ├── intro.md
│   │   └── overview.md
│   └── /chapter-2/
│       └── details.md
│
└── /my-project-2/           # Document project 2
    └── ...
```

### File Processing Order
Files and directories are processed in **alphabetical order**. For predictable ordering, consider prefixing with numbers:
```
/docs/
  /01-introduction/
    01-overview.md
    02-getting-started.md
  /02-architecture/
    01-system-design.md
    02-components.md
```

---

## 7. Technical Considerations

### Technology Stack

| Component | Technology | Rationale |
|-----------|-----------|-----------|
| **Python Environment** | `uv` | Extremely fast, modern package manager. Replaces pip/venv with better performance |
| **Scripting Language** | Python 3.9+ | Robust file manipulation, process management, and cross-platform support |
| **Build Orchestrator** | Bash Script | Simple CLI interface, manages Docker lifecycle |
| **Conversion Engine** | Pandoc 2.x+ | Industry-standard document converter with extensive format support |
| **Diagram Rendering** | Docker | Ensures consistent environment across all machines |
| | `plantuml/plantuml-server` | Official PlantUML server image |
| | `ghcr.io/mermaid-js/mermaid-live-editor` | Well-maintained Mermaid renderer |
| **Pandoc Extension** | Lua Filter (`pandoc-ext/diagram`) | Powerful Pandoc customization for external API calls |
| **PDF Engine** | XeLaTeX | Modern LaTeX with native Unicode/UTF-8 support |

### Dependencies

**System Requirements:**
- Docker (for diagram servers)
- Pandoc 2.x or higher
- LaTeX distribution (TeX Live or MiKTeX)
- `uv` (Python package manager)
- Bash shell (Linux/macOS/WSL)

**Python Dependencies (in `pyproject.toml`):**
- Any required libraries for file manipulation
- HTTP request libraries (e.g., `requests`) if Python handles API calls

### Installation & Setup

1. **Install Prerequisites:**
   ```bash
   # Install Docker (varies by OS)
   # Install Pandoc and LaTeX (varies by OS)
   # Install uv
   curl -LsSf https://astral.sh/uv/install.sh | sh
   ```

2. **Project Setup:**
   ```bash
   cd document-workspace
   uv venv                    # Create virtual environment
   uv pip sync pyproject.toml # Install dependencies
   ```

3. **Build Documentation:**
   ```bash
   ./build.sh --dir=./my-project-1
   ```

### Build Workflow

1. User executes: `./build.sh --dir=./my-project-1`
2. `build.sh`:
   - Validates `--dir` parameter
   - Starts Docker containers (`plantuml-server`, `mermaid-server`)
   - Waits for container readiness
   - Calls: `./.venv/bin/python build.py ./my-project-1`
3. `build.py`:
   - Scans directory recursively (alphabetical order)
   - Adjusts header levels based on depth
   - Aggregates content to temporary file: `my-project-1_combined.md`
   - Calls Pandoc with Lua filter and appropriate arguments
4. Pandoc + Lua Filter:
   - Processes combined Markdown
   - Lua filter intercepts diagram code blocks
   - Sends diagram code to Docker servers, receives images
   - Replaces code blocks with images
   - XeLaTeX generates final PDF: `my-project-1.pdf`
5. Cleanup:
   - Delete temporary file
   - Stop and remove Docker containers
   - Display success message

---

## 8. Success Metrics

### Primary Metrics

**1. Adoption Rate**
- **Target:** 80% of team members successfully use the tool within the first month of introduction
- **Measurement:** Track number of unique users who successfully generate at least one PDF
- **Timeline:** Measure after 1 month, 3 months, and 6 months

**2. Consistency**
- **Target:** 100% reproducibility - Same source files produce byte-identical PDFs across different machines
- **Measurement:** Hash comparison of PDFs generated from identical sources on different systems
- **Validation:** Test on at least 3 different machines (different OS/configurations)

**3. Build Time**
- **Target:** Complete build in under 2 minutes for typical documentation (20-30 pages, 10-15 diagrams)
- **Baseline:** Manual process takes 30+ minutes
- **Measurement:** Track build duration from `build.sh` execution to PDF output
- **Performance goals:**
  - Small docs (5-10 pages): < 30 seconds
  - Medium docs (20-30 pages): < 2 minutes
  - Large docs (50+ pages): < 5 minutes

### Secondary Metrics

**4. Error Rate**
- **Target:** < 5% build failure rate due to tool issues (exclude user errors like invalid diagram syntax)
- **Measurement:** Ratio of failed builds to total builds

**5. User Satisfaction**
- **Target:** 90% of users report satisfaction with the tool
- **Measurement:** Simple survey after 1 month of usage

---

## 9. Open Questions

1. **LaTeX Template Customization**
   Should we provide a default custom LaTeX template for consistent branding, or rely on Pandoc's defaults? If custom, who will design it?

2. **Diagram Image Format**
   Should diagrams be rendered as PNG, SVG, or both (with a configurable option)? SVG provides better quality but larger file size.

3. **Caching Strategy**
   Should we implement diagram caching to speed up rebuilds when diagrams haven't changed? This adds complexity but improves iteration time.

4. **Version Control Integration**
   Should the tool automatically detect and include git commit hash or version info in the PDF footer?

5. **Configuration File**
   Should we support a configuration file (e.g., `build.config.json`) for per-project settings like custom styling, output location, or diagram server URLs?

6. **Multiple Output Locations**
   Should the PDF be placed in the source directory, a dedicated `/output` directory, or user-configurable location?

7. **Logging Level**
   What level of verbosity should the default output have? Should we support a `--verbose` flag for debugging?

8. **Error Recovery**
   For diagram rendering failures, should we offer a `--skip-diagrams` flag to generate the PDF without diagrams as a fallback?

---

## 10. Acceptance Checklist

Before considering this feature complete, verify:

- [ ] `build.sh` successfully builds PDFs with a single command
- [ ] Directory structure correctly maps to PDF section hierarchy
- [ ] Files are processed in alphabetical order
- [ ] PlantUML diagrams render correctly
- [ ] Mermaid diagrams render correctly
- [ ] PDF includes working table of contents
- [ ] PDF includes section numbering
- [ ] Unicode characters display correctly in PDF
- [ ] Docker containers start and stop automatically
- [ ] Build fails gracefully with clear error messages when issues occur
- [ ] Same source produces identical PDFs on different machines
- [ ] Build completes in under 2 minutes for medium-sized docs
- [ ] `uv venv` and `uv pip sync` successfully set up environment
- [ ] README includes clear installation and usage instructions
- [ ] All required dependencies are documented

---

## Appendix: Example Usage

```bash
# Initial setup (one-time)
cd document-workspace
uv venv
uv sync

# Build a document project
./build.sh --dir=./my-project-1

# Expected output
Starting PlantUML server...
Starting Mermaid server...
Servers ready.
Scanning ./my-project-1...
Found 15 Markdown files.
Aggregating content...
Rendering diagrams...
  - PlantUML: 5 diagrams rendered
  - Mermaid: 3 diagrams rendered
Generating PDF...
Success! Output: my-project-1.pdf
Cleaning up...
Done.
   