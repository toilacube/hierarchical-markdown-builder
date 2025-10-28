#!/usr/bin/env python3
"""
Markdown-to-PDF Builder - Core Build Script

This script recursively scans a directory for markdown files, adjusts header levels
based on directory depth, aggregates content, and generates a combined markdown file
for PDF conversion via Pandoc.
"""

import argparse
import atexit
import re
import sys
from pathlib import Path
from typing import List, Optional

# Global variable to track temporary file for cleanup
_temp_file_to_cleanup: Optional[Path] = None


def cleanup_temp_file(verbose: bool = False) -> None:
    """Remove temporary combined markdown file if it exists."""
    global _temp_file_to_cleanup

    if _temp_file_to_cleanup and _temp_file_to_cleanup.exists():
        try:
            _temp_file_to_cleanup.unlink()
            if verbose:
                print(f"Cleaned up temporary file: {_temp_file_to_cleanup}")
        except Exception as e:
            print(f"Warning: Could not remove temporary file {_temp_file_to_cleanup}: {e}", file=sys.stderr)


def scan_markdown_files(directory: Path, verbose: bool = False) -> List[Path]:
    """
    Recursively scan directory tree and collect all .md files in alphabetical order.

    Args:
        directory: Root directory to scan
        verbose: Enable verbose logging

    Returns:
        List of Path objects for all .md files found, sorted alphabetically
    """
    markdown_files = []

    if verbose:
        print(f"Scanning directory: {directory}")

    # Use rglob to recursively find all .md files
    for md_file in directory.rglob("*.md"):
        # Skip if it's a directory (shouldn't happen with rglob, but being defensive)
        if md_file.is_file():
            markdown_files.append(md_file)
            if verbose:
                print(f"  Found: {md_file.relative_to(directory)}")

    # Sort files alphabetically by their full path
    markdown_files.sort()

    if verbose:
        print(f"Total markdown files found: {len(markdown_files)}")

    return markdown_files


def adjust_header_levels(content: str, depth_increase: int) -> str:
    """
    Adjust markdown header levels by increasing them based on directory depth.

    Args:
        content: Original markdown content
        depth_increase: Number of levels to increase headers (e.g., 1 means # becomes ##)

    Returns:
        Adjusted markdown content with increased header levels
    """
    if depth_increase <= 0:
        return content

    lines = content.split('\n')
    adjusted_lines = []

    for line in lines:
        # Match markdown headers (one or more # at start of line, followed by space)
        header_match = re.match(r'^(#+)\s+(.*)$', line)

        if header_match:
            # Extract current header level and content
            current_hashes = header_match.group(1)
            header_text = header_match.group(2)

            # Add additional # symbols based on depth increase
            new_hashes = '#' * (len(current_hashes) + depth_increase)
            adjusted_line = f"{new_hashes} {header_text}"
            adjusted_lines.append(adjusted_line)
        else:
            # Not a header, keep as-is
            adjusted_lines.append(line)

    return '\n'.join(adjusted_lines)


def directory_to_header(directory_name: str, depth: int) -> str:
    """
    Convert a directory name to a markdown header based on its depth level.

    Args:
        directory_name: Name of the directory
        depth: Directory depth level (1 = #, 2 = ##, etc.)

    Returns:
        Markdown header string
    """
    # Ensure depth is at least 1
    if depth < 1:
        depth = 1

    # Create appropriate number of # symbols based on depth
    hashes = '#' * depth

    # Clean up directory name for display (remove numbering prefixes if present)
    # For example: "01-introduction" becomes "Introduction"
    clean_name = re.sub(r'^\d+[-_]', '', directory_name)

    # Replace hyphens and underscores with spaces and title case
    clean_name = clean_name.replace('-', ' ').replace('_', ' ').title()

    return f"{hashes} {clean_name}"


def aggregate_markdown_content(
    markdown_files: List[Path],
    root_dir: Path,
    output_file: Path,
    verbose: bool = False
) -> None:
    """
    Aggregate markdown files into a single combined file with adjusted headers.

    Args:
        markdown_files: List of markdown file paths to aggregate
        root_dir: Root directory for calculating relative paths and depth
        output_file: Path to output combined markdown file
        verbose: Enable verbose logging
    """
    if verbose:
        print(f"\nAggregating content into: {output_file}")

    with open(output_file, 'w', encoding='utf-8') as outfile:
        # Track which directories we've already added headers for
        processed_dirs = set()

        for md_file in markdown_files:
            if verbose:
                print(f"  Processing: {md_file.relative_to(root_dir)}")

            # Calculate relative path and depth
            relative_path = md_file.relative_to(root_dir)

            # Get all parent directories (excluding root)
            parent_dirs = relative_path.parents[:-1]  # [:-1] excludes the root (.)

            # Process each parent directory in order (from root to file)
            for i, parent_dir in enumerate(reversed(parent_dirs)):
                dir_path = root_dir / parent_dir

                # Only add directory header if we haven't processed this directory yet
                if dir_path not in processed_dirs:
                    processed_dirs.add(dir_path)

                    # Calculate depth (how many levels deep from root)
                    depth = len(parent_dir.parts)

                    # Create header for this directory
                    dir_header = directory_to_header(parent_dir.name, depth)
                    outfile.write(f"{dir_header}\n\n")

                    if verbose:
                        print(f"    Added directory header: {dir_header}")

            # Read the markdown file content
            try:
                with open(md_file, 'r', encoding='utf-8') as infile:
                    content = infile.read()
            except Exception as e:
                print(f"Warning: Could not read file {md_file}: {e}")
                continue

            # Calculate how many levels deep this file is
            file_depth = len(relative_path.parents) - 1  # -1 because parents includes '.'

            # Adjust header levels in the content based on depth
            adjusted_content = adjust_header_levels(content, file_depth)

            # Write the adjusted content to output file
            outfile.write(adjusted_content)

            # Add spacing between files
            if not adjusted_content.endswith('\n'):
                outfile.write('\n')
            outfile.write('\n')

    if verbose:
        print(f"\nAggregation complete: {output_file}")


def main():
    """Main entry point for the build script."""
    global _temp_file_to_cleanup

    parser = argparse.ArgumentParser(
        description="Aggregate markdown files from a directory tree into a single combined file."
    )
    parser.add_argument(
        "directory",
        type=str,
        help="Path to the directory containing markdown files to process"
    )
    parser.add_argument(
        "-o", "--output",
        type=str,
        default=None,
        help="Custom output PDF filename (without .pdf extension). If not specified, uses directory name."
    )
    parser.add_argument(
        "-v", "--verbose",
        action="store_true",
        help="Enable verbose logging output"
    )

    args = parser.parse_args()

    # Convert directory path to Path object
    source_dir = Path(args.directory)

    # Validate that the directory exists
    if not source_dir.exists():
        print(f"Error: Directory does not exist: {source_dir}", file=sys.stderr)
        return 1

    # Validate that the path is actually a directory
    if not source_dir.is_dir():
        print(f"Error: Path is not a directory: {source_dir}", file=sys.stderr)
        return 1

    if args.verbose:
        print(f"Processing directory: {source_dir}")

    # Scan for markdown files
    markdown_files = scan_markdown_files(source_dir, verbose=args.verbose)

    # Check if any markdown files were found
    if not markdown_files:
        print(f"Error: No markdown files (.md) found in directory: {source_dir}", file=sys.stderr)
        return 1

    # Generate output filename based on directory name or custom output name
    if args.output:
        output_basename = args.output
    else:
        output_basename = source_dir.name

    combined_file = Path(f"{output_basename}_combined.md")

    # Track the temporary file for cleanup
    _temp_file_to_cleanup = combined_file

    # Register cleanup function to run on exit (success or failure)
    atexit.register(cleanup_temp_file, verbose=args.verbose)

    # Aggregate markdown content
    aggregate_markdown_content(
        markdown_files,
        source_dir,
        combined_file,
        verbose=args.verbose
    )

    if args.verbose:
        print(f"\nCombined markdown file created: {combined_file}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
