# Hierarchical Markdown to PDF Builder

A build system that converts hierarchical markdown documentation into PDF output with automatic diagram rendering support.

## Demo 

**Folder Structure:**

![Folder Structure](docs/images/example_hierarchical_markdown.png)

**PDF Output:**

![Example output](docs/images/example_output_1.png)
![Example output](docs/images/example_output_2.png)

## Tech Stack

- **Python 3.12**: Core build logic for markdown aggregation and header level adjustment
- **Bash**: Build orchestration and Docker container management
- **Pandoc**: Markdown to PDF conversion engine
- **Lua**: Pandoc filter for diagram rendering integration
- **Docker**: PlantUML and Mermaid rendering servers
- **XeLaTeX**: PDF typesetting engine

## Prerequisites

- Docker
- Pandoc
- LaTeX (XeLaTeX) with `texlive-xetex` and `texlive-latex-extra`
- uv (Python package manager)
- Python 3.12

## Usage

### Basic Command

To build a PDF from a directory containing markdown files:

```bash
./build.sh --dir=./path/to/markdown/directory
```

### Examples

**Build documentation from a local directory:**

```bash
./build.sh --dir=./docs
```

**Build from a project documentation folder:**

```bash
./build.sh --dir=./my-project-docs
```

**Build from an absolute path:**

```bash
./build.sh --dir=/home/user/documentation
```

### Output

The script generates:

- A combined markdown file (temporary, cleaned up after build)
- A PDF file named after the source directory (e.g., `my-docs.pdf`)
- Temporary diagram images (automatically cleaned up)

### Supported Diagram Types

The build system automatically renders diagrams embedded in code blocks:

- **PlantUML**: Supported via Docker image `plantuml/plantuml-server:jetty`
  - Sequence diagrams, class diagrams, component diagrams, use case diagrams, and more
  - Use ` ```plantuml ` code blocks in markdown

- **Mermaid**: Supported via Docker image `ghcr.io/mermaid-js/mermaid-cli:latest`
  - Flowcharts, sequence diagrams, Gantt charts, ER diagrams, and more
  - Use ` ```mermaid ` code blocks in markdown
