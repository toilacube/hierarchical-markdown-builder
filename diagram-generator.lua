-- diagram-generator.lua
-- Pandoc Lua filter for rendering PlantUML and Mermaid diagrams

-- This filter intercepts code blocks with 'plantuml' or 'mermaid' language identifiers
-- and converts them to images by calling Docker-based rendering servers

local pandoc = require 'pandoc'

-- Note: Temporary image files are created with os.tmpname() and saved with .png extension
-- These files will persist until the PDF generation is complete
-- The bash orchestration script (build.sh) is responsible for cleaning up these files
-- after Pandoc finishes converting the markdown to PDF

-- Function to make HTTP POST request to PlantUML server
-- Returns the image data as a string, or nil on error
local function call_plantuml_api(diagram_code)
  local server_url = 'http://localhost:8080/plantuml/png/'

  -- Create a temporary file with the diagram code
  local temp_input = os.tmpname()
  local f = io.open(temp_input, 'w')
  if not f then
    io.stderr:write('Error: Could not create temporary file for PlantUML input\n')
    return nil
  end
  f:write(diagram_code)
  f:close()

  -- Use curl to POST the diagram code to the PlantUML server
  -- Add timeout, connection timeout, and write HTTP status to temp file
  local temp_output = os.tmpname()
  local temp_http_code = os.tmpname()
  local curl_command = string.format(
    'curl -s -X POST --connect-timeout 10 --max-time 30 --data-binary @%s -o %s -w "%%{http_code}" %s > %s 2>&1',
    temp_input,
    temp_output,
    server_url,
    temp_http_code
  )

  local exit_code = os.execute(curl_command)

  -- Clean up input file
  os.remove(temp_input)

  -- Read HTTP status code
  local http_code_file = io.open(temp_http_code, 'r')
  local http_code = http_code_file and http_code_file:read('*all') or ''
  if http_code_file then
    http_code_file:close()
  end
  os.remove(temp_http_code)

  -- Check if curl succeeded
  if exit_code ~= 0 and exit_code ~= true then
    io.stderr:write('Error: Failed to connect to PlantUML server at ' .. server_url .. '\n')
    io.stderr:write('  This may indicate the server is not running or unreachable.\n')
    io.stderr:write('  Please ensure Docker container is running: docker ps | grep plantuml\n')
    os.remove(temp_output)
    return nil
  end

  -- Check HTTP status code
  if http_code and http_code ~= '' then
    local code = tonumber(http_code:match('%d+'))
    if code and (code < 200 or code >= 300) then
      io.stderr:write('Error: PlantUML server returned HTTP status ' .. code .. '\n')
      if code == 400 then
        io.stderr:write('  HTTP 400: Invalid diagram syntax or malformed request\n')
      elseif code == 404 then
        io.stderr:write('  HTTP 404: PlantUML endpoint not found\n')
      elseif code == 500 then
        io.stderr:write('  HTTP 500: PlantUML server internal error (check diagram syntax)\n')
      elseif code == 503 then
        io.stderr:write('  HTTP 503: PlantUML server unavailable\n')
      end
      os.remove(temp_output)
      return nil
    end
  end

  -- Read the response (image data)
  local output_file = io.open(temp_output, 'rb')
  if not output_file then
    io.stderr:write('Error: Could not read PlantUML server response\n')
    os.remove(temp_output)
    return nil
  end

  local image_data = output_file:read('*all')
  output_file:close()

  -- Clean up output file
  os.remove(temp_output)

  -- Validate that we got actual image data
  if not image_data or #image_data == 0 then
    io.stderr:write('Error: PlantUML server returned empty response\n')
    return nil
  end

  return image_data
end

-- Function to encode string to base64 (URL-safe)
-- Uses base64 command-line tool
local function base64_encode(str)
  local temp_input = os.tmpname()
  local temp_output = os.tmpname()

  -- Write string to temporary file
  local f = io.open(temp_input, 'w')
  if not f then
    io.stderr:write('Error: Could not create temporary file for base64 encoding\n')
    return nil
  end
  f:write(str)
  f:close()

  -- Encode using base64 command (URL-safe with -w0 for no line wrapping)
  local encode_command = string.format(
    'base64 -w0 < %s > %s',
    temp_input,
    temp_output
  )

  local exit_code = os.execute(encode_command)
  os.remove(temp_input)

  if exit_code ~= 0 and exit_code ~= true then
    io.stderr:write('Error: Failed to base64 encode Mermaid diagram\n')
    os.remove(temp_output)
    return nil
  end

  -- Read encoded string
  local output_file = io.open(temp_output, 'r')
  if not output_file then
    io.stderr:write('Error: Could not read base64 encoded output\n')
    os.remove(temp_output)
    return nil
  end

  local encoded = output_file:read('*all')
  output_file:close()
  os.remove(temp_output)

  -- URL-safe base64: replace + with -, / with _, and remove = padding
  encoded = encoded:gsub('+', '-'):gsub('/', '_'):gsub('=', ''):gsub('\n', '')

  return encoded
end

-- Function to make HTTP GET request to Mermaid server
-- Returns the image data as a string, or nil on error
local function call_mermaid_api(diagram_code)
  -- For local mermaid.ink server running on port 3000
  local server_url = 'http://localhost:3000/img/'

  -- Base64 encode the diagram code (URL-safe)
  local encoded = base64_encode(diagram_code)
  if not encoded then
    io.stderr:write('Error: Failed to encode Mermaid diagram\n')
    return nil
  end

  -- Construct the full URL
  local full_url = server_url .. encoded

  -- Use curl to GET the diagram image
  -- Add timeout, connection timeout, and write HTTP status to temp file
  local temp_output = os.tmpname()
  local temp_http_code = os.tmpname()
  local curl_command = string.format(
    'curl -s --connect-timeout 10 --max-time 30 -o %s -w "%%{http_code}" "%s" > %s 2>&1',
    temp_output,
    full_url,
    temp_http_code
  )

  local exit_code = os.execute(curl_command)

  -- Read HTTP status code
  local http_code_file = io.open(temp_http_code, 'r')
  local http_code = http_code_file and http_code_file:read('*all') or ''
  if http_code_file then
    http_code_file:close()
  end
  os.remove(temp_http_code)

  -- Check if curl succeeded
  if exit_code ~= 0 and exit_code ~= true then
    io.stderr:write('Error: Failed to connect to Mermaid server at ' .. server_url .. '\n')
    io.stderr:write('  This may indicate the server is not running or unreachable.\n')
    io.stderr:write('  Please ensure Docker container is running: docker ps | grep mermaid\n')
    os.remove(temp_output)
    return nil
  end

  -- Check HTTP status code
  if http_code and http_code ~= '' then
    local code = tonumber(http_code:match('%d+'))
    if code and (code < 200 or code >= 300) then
      io.stderr:write('Error: Mermaid server returned HTTP status ' .. code .. '\n')
      if code == 400 then
        io.stderr:write('  HTTP 400: Invalid diagram syntax or malformed request\n')
      elseif code == 404 then
        io.stderr:write('  HTTP 404: Mermaid endpoint not found\n')
      elseif code == 500 then
        io.stderr:write('  HTTP 500: Mermaid server internal error (check diagram syntax)\n')
      elseif code == 503 then
        io.stderr:write('  HTTP 503: Mermaid server unavailable\n')
      end
      os.remove(temp_output)
      return nil
    end
  end

  -- Read the response (image data)
  local output_file = io.open(temp_output, 'rb')
  if not output_file then
    io.stderr:write('Error: Could not read Mermaid server response\n')
    os.remove(temp_output)
    return nil
  end

  local image_data = output_file:read('*all')
  output_file:close()

  -- Clean up output file
  os.remove(temp_output)

  -- Validate that we got actual image data
  if not image_data or #image_data == 0 then
    io.stderr:write('Error: Mermaid server returned empty response\n')
    return nil
  end

  return image_data
end

-- Function to save image data to a temporary file
-- Returns the file path, or nil on error
local function save_image_to_temp_file(image_data, extension)
  -- Generate a unique temporary filename with proper extension
  local temp_file = os.tmpname() .. '.' .. extension

  -- Write image data to file in binary mode
  local f = io.open(temp_file, 'wb')
  if not f then
    io.stderr:write('Error: Could not create temporary image file: ' .. temp_file .. '\n')
    return nil
  end

  f:write(image_data)
  f:close()

  io.stderr:write('Saved diagram image to: ' .. temp_file .. '\n')
  return temp_file
end

-- Helper function to get a preview of diagram code for error messages
-- Returns the first N characters (default 60) of the diagram code
local function get_diagram_preview(text, max_length)
  max_length = max_length or 60
  if not text or text == '' then
    return '(empty)'
  end

  -- Remove leading/trailing whitespace and get first line or first N chars
  local preview = text:gsub('^%s+', ''):gsub('%s+$', '')
  local first_line = preview:match('([^\n]+)')

  if first_line and #first_line <= max_length then
    return first_line
  elseif #preview <= max_length then
    return preview:gsub('\n', ' ')
  else
    return preview:sub(1, max_length):gsub('\n', ' ') .. '...'
  end
end

-- Helper function to check if a code block has a specific language class
local function has_language_class(block, language)
  for _, class in ipairs(block.classes) do
    if class == language then
      return true
    end
  end
  return false
end

-- Filter function that processes CodeBlock elements
function CodeBlock(block)
  -- The block.classes table contains the language identifier
  -- block.text contains the diagram code

  -- Process PlantUML diagrams
  -- Check if this code block is marked as 'plantuml'
  if has_language_class(block, 'plantuml') then
    -- Validate that the block has content
    if not block.text or block.text == '' then
      io.stderr:write('Warning: Empty PlantUML code block found, skipping\n')
      return block
    end

    -- Call PlantUML API to render the diagram
    local image_data = call_plantuml_api(block.text)
    if not image_data then
      local preview = get_diagram_preview(block.text)
      io.stderr:write('Error: Failed to render PlantUML diagram, keeping original code block\n')
      io.stderr:write('  Diagram preview: ' .. preview .. '\n')
      return block
    end

    -- Save the rendered image to a temporary file
    local image_file = save_image_to_temp_file(image_data, 'png')
    if not image_file then
      io.stderr:write('Error: Failed to save PlantUML image, keeping original code block\n')
      return block
    end

    -- Convert the code block to a Pandoc Image element
    -- pandoc.Image takes: caption (Inlines), src (string), title (string), attr (Attr)
    local caption = pandoc.Str("PlantUML Diagram")
    local image = pandoc.Image({caption}, image_file, "", pandoc.Attr("", {}, {}))

    -- Return the image wrapped in a Para (paragraph) element
    -- This ensures proper rendering in the output document
    return pandoc.Para({image})
  end

  -- Process Mermaid diagrams
  -- Check if this code block is marked as 'mermaid'
  if has_language_class(block, 'mermaid') then
    -- Validate that the block has content
    if not block.text or block.text == '' then
      io.stderr:write('Warning: Empty Mermaid code block found, skipping\n')
      return block
    end

    -- Call Mermaid API to render the diagram
    local image_data = call_mermaid_api(block.text)
    if not image_data then
      local preview = get_diagram_preview(block.text)
      io.stderr:write('Error: Failed to render Mermaid diagram, keeping original code block\n')
      io.stderr:write('  Diagram preview: ' .. preview .. '\n')
      return block
    end

    -- Save the rendered image to a temporary file
    local image_file = save_image_to_temp_file(image_data, 'png')
    if not image_file then
      io.stderr:write('Error: Failed to save Mermaid image, keeping original code block\n')
      return block
    end

    -- Convert the code block to a Pandoc Image element
    -- pandoc.Image takes: caption (Inlines), src (string), title (string), attr (Attr)
    local caption = pandoc.Str("Mermaid Diagram")
    local image = pandoc.Image({caption}, image_file, "", pandoc.Attr("", {}, {}))

    -- Return the image wrapped in a Para (paragraph) element
    -- This ensures proper rendering in the output document
    return pandoc.Para({image})
  end

  -- Return unmodified block for other code blocks
  return block
end

-- Return the filter functions to Pandoc
return {
  { CodeBlock = CodeBlock }
}
