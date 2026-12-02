# ExpanCheck

ExpanCheck is a Bash-based web reconnaissance runner. It discovers subdomains,
crawls pages on the target hosts, reduces the discovered URLs, and runs
available security checks against the results.

## Requirements

The following tools are used when available:

- `subfinder` for subdomain discovery
- `katana` for page crawling
- `nuclei` for WAF, CVE, exposure, and file-upload checks
- `dalfox` for reflected XSS checks
- `sqlmap` for SQL injection checks

Subfinder and Katana failures do not stop the rest of the run. Other check
scripts are also run independently, so a failed check does not prevent the
remaining checks from starting.

## Usage

Make sure the scripts are executable, then run ExpanCheck with a target:

```bash
./expancheck.sh example.com
```

A full HTTP or HTTPS URL can also be used:

```bash
./expancheck.sh https://example.com
./expancheck.sh http://example.com:81
```

An optional Cookie header can be passed to the crawler and supported checks:

```bash
./expancheck.sh example.com "session=abc123"
```

## Results

Results are written beneath `results/<target>/`. Bare host targets and full URLs
use the same host-based directory name.

Typical files include:

- `subs.txt` - discovered subdomains
- `links.txt` - deduplicated crawled URLs
- `nuclei-waf.txt` - WAF and firewall findings
- `nuclei-cve.txt` - CVE findings
- `nuclei-exposures.txt` - exposed log and backup findings
- `nuclei-file-uploads.txt` - file-upload findings

Dalfox writes its findings directly to the console, while sqlmap manages its
own session output.

## URL filtering

ExpanCheck removes common static assets, image and script framework noise,
and repeated URL parameter patterns before running the check scripts. URLs
are crawled only when they stay on the target host.

## Authorization

Only run ExpanCheck against systems and hosts that you own or have explicit
permission to test.
