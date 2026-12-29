require 'erubi'

def content_tag(element, body=nil, options={})
  attr = options.map {|key, value| "#{Erubi.h key}=\"#{Erubi.h value}\""}.join(' ')
  attr = ' ' + attr unless attr.empty?
  unless body.nil?
    "<#{Erubi.h element}#{attr}>#{Erubi.h body}</#{Erubi.h element}>"
  else
    "<#{Erubi.h element}#{attr} />"
  end
end

# The types of link that are used in SI files and are safe to display
SAFE_URL_SCHEMES = ['http', 'https', 'mailto', 'postal', 'sms', 'tel']

# Check that it is safe to link to a URL that came from somebody else
# For example 'javascript:' URLs would run a script on our site when clicked on
def safe_url?(url)
  # Web browsers ignore leading control characters/spaces and any tabs/newlines
  url = url.to_s.scrub('').sub(/\A[\x00-\x20]+/, '').delete("\t\r\n")
  scheme = url[/\A([^\/?#:]*):/, 1]
  scheme.nil? || SAFE_URL_SCHEMES.include?(scheme.downcase)
end

# Displays just the text, if it isn't safe to link to the URL
def link_to(text, href=nil, options={})
  options[:href] ||= (href || text)
  if safe_url?(options[:href])
    content_tag('a', text, options)
  else
    Erubi.h(text)
  end
end

# Render a JSON-LD template, so that it can be put inside a <script> element
def embed_jsonld(template)
  # Escape '<', otherwise '</script>' in a string would end the script element
  render(template, :engine => 'yajl').gsub('<') { '\u003c' }
end

def nav_item(text, href)
  options = {:class => 'nav-link'}
  if request.path.start_with?(href)
    options = {:class => 'nav-link active', 'aria-current' => 'page'}
  end
  "<li class='nav-item'>" +
  link_to(text, href, options) +
  "</li>"
end

def link_to_authority(authority)
  if authority && authority.fqdn
    link_to(authority.fqdn, authority.path)
  else
    tick_cross(false) + ' No RadioDNS'
  end
end

def tick_cross(bool)
  if bool
    '<span class="tick-cross" style="color: green">✓</span>'
  else
    '<span class="tick-cross" style="color: red">✗</span>'
  end
end

def canonical_url
  "https://www.radiodns.uk" + request.path
end

def pretty_filesize(path)
  fullpath = File.join('public', path)
  bytes = File.size(fullpath)
  "#{bytes / 1024}k"
end

def format_csv(csv, objects, *keys)
  # Header Row
  csv << keys.map {|key| key.to_s.gsub(/_/,' ').titleize}

  # Data Row
  objects.each do |obj|
    csv << keys.map {|key| obj.send(key)}
  end
end

def format_power(kilowatts)
  if kilowatts >= 1.0
    format("%2.2f kW", kilowatts)
  else
    format("%d Watts", kilowatts * 1000)
  end
end
