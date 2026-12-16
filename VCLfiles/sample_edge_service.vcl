acl office_allowlist {
  "203.0.113.0"/24;
  "198.51.100.10";
}

backend F_origin_api {
  .host = "api-origin.example.com";
  .port = "443";
  .ssl = true;
  .ssl_cert_hostname = "api-origin.example.com";
  .ssl_sni_hostname = "api-origin.example.com";
  .first_byte_timeout = 15s;
}

sub vcl_recv {
#FASTLY recv

  set req.backend = F_origin_api;

  if (!req.http.Fastly-SSL) {
    error 801 "Force HTTPS";
  }

  # Admin route check (note: evaluate how Origin Shielding, X-SigSci-* headers, and query strings behave here)
  if (req.url.path ~ "^/admin" && client.ip !~ office_allowlist) {
    error 403 "Forbidden";
  }

  if (req.request != "GET" && req.request != "HEAD") {
    return(pass);
  }

  return(lookup);
}

sub vcl_fetch {
#FASTLY fetch

  if (beresp.status == 200) {
    set beresp.ttl = 300s;
  }

  return(deliver);
}

sub vcl_deliver {
#FASTLY deliver

  return(deliver);
}

sub vcl_error {
#FASTLY error

  if (obj.status == 801) {
    set obj.status = 301;
    set obj.response = "Moved Permanently";
    set obj.http.Location = "https://" + req.http.Host + req.url;
    synthetic {""};
    return(deliver);
  }
}
