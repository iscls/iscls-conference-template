#!/usr/bin/env ruby

require "cgi"
require "date"
require "fileutils"
require "kramdown"
require "open3"
require "tmpdir"
require "uri"
require "yaml"

root = File.expand_path("..", __dir__)
read_yaml = ->(path) { YAML.safe_load(File.read(File.join(root, path)), permitted_classes: [Date]) }
faq = read_yaml.call("_data/faq.yml")
conference = read_yaml.call("_data/conference.yml")
config = read_yaml.call("_config.yml")
escape = ->(text) { CGI.escapeHTML(text.to_s) }

%w[pandoc xelatex].each do |command|
  unless system(command, "--version", out: File::NULL, err: File::NULL)
    abort "#{command} is required to generate the FAQ PDF."
  end
end

# XeLaTeX on macOS may not discover fonts that Fontconfig can locate.
font_arguments = ["--variable", "mainfont=Fira Sans"]
begin
  fonts = {}
  { "regular" => "Regular", "BoldFont" => "Bold", "ItalicFont" => "Italic", "BoldItalicFont" => "Bold Italic" }.each do |key, style|
    path, status = Open3.capture2("fc-match", "-f", "%{file}", "Fira Sans:style=#{style}")
    fonts[key] = path if status.success? && File.file?(path)
  end
  if fonts.size == 4 && fonts.values.map { |path| File.dirname(path) }.uniq.size == 1
    directory = File.dirname(fonts.fetch("regular"))
    font_arguments = ["--variable", "mainfont=#{File.basename(fonts.delete('regular'))}"]
    options = "Path={#{directory}/}," + fonts.map { |feature, path| "#{feature}={#{File.basename(path)}}" }.join(",")
    font_arguments += ["--variable", "mainfontoptions=#{options}"]
  end
rescue Errno::ENOENT
  # On systems without Fontconfig, use XeLaTeX's normal font discovery.
end

site_url = config.fetch("url").sub(%r{/+$}, "")
baseurl = config.fetch("baseurl", "").sub(%r{^/+}, "").sub(%r{/+$}, "")
site_base = [site_url, baseurl].reject(&:empty?).join("/") + "/"
title = "#{conference.fetch('short_title')}: Frequently Asked Questions"
updated = Date.parse(faq.fetch("updated").to_s).strftime("%-d %B %Y")

body = faq.fetch("sections").map do |section|
  questions = section.fetch("questions").map do |item|
    answer = Kramdown::Document.new(item.fetch("answer")).to_html
    "<h2>#{escape.call(item.fetch('question'))}</h2>\n#{answer}"
  end.join("\n")
  "<h1>#{escape.call(section.fetch('title'))}</h1>\n#{questions}"
end.join("\n")

# PDF links must work without the surrounding website or a local preview server.
body = body.gsub(/href="([^"]+)"/) do |attribute|
  href = CGI.unescapeHTML(Regexp.last_match(1))
  if href.start_with?("./")
    "href=\"#{escape.call(URI.join(site_base, href).to_s)}\""
  else
    attribute
  end
end

output = File.expand_path(faq.fetch("pdf_output"), root)
abort "FAQ PDF must be stored inside the repository." unless output.start_with?(root + "/")
output = File.realpath(output) if File.symlink?(output)
FileUtils.mkdir_p(File.dirname(output))

Dir.mktmpdir("iscls-faq-") do |directory|
  html_path = File.join(directory, "faq.html")
  pdf_path = File.join(directory, "faq.pdf")
  File.write(html_path, "<!DOCTYPE html><html><head><meta charset=\"utf-8\"></head><body>#{body}</body></html>")
  success = system(
    "pandoc", html_path, "--from=html", "--standalone", "--pdf-engine=xelatex",
    "--metadata", "title=#{title}",
    "--metadata", "date=Information as of #{updated}",
    "--variable", "papersize=a4",
    "--variable", "geometry:margin=22mm",
    "--variable", "fontsize=10pt",
    *font_arguments,
    "--variable", "colorlinks=true",
    "--variable", "urlcolor=teal",
    "--output", pdf_path
  )
  abort "FAQ PDF generation failed; the existing PDF was left unchanged." unless success
  FileUtils.mv(pdf_path, output)
end

puts "Generated #{output.delete_prefix(root + '/')} from _data/faq.yml"
