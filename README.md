# 🔗 ReconChain


**An automated reconnaissance pipeline that chains powerful discovery tools for efficient web application testing**

[Features](#-features) • [Installation](#-installation) • [Usage](#-usage) • [Examples](#-examples) • [Integration](#-burpsuite-integration)



---

## 🎯 Overview

**ReconChain** is a Bash-powered reconnaissance automation script designed for security researchers, penetration testers, and bug bounty hunters. It orchestrates five industry-standard tools into a seamless pipeline, transforming a single domain into a comprehensive attack surface map ready for manual testing in BurpSuite.

### The Pipeline

```
🔍 subfinder  →  🌐 dnsx  →  🔓 naabu  →  🌍 httpx  →  🕷️ katana
   (discover)    (resolve)   (scan)     (probe)     (crawl)
```

## ✨ Features

- 🔗 **Automated Tool Chaining** - Five tools, one command
- 🎯 **BurpSuite Integration** - Direct proxy support + import files
- 📊 **Detailed Reporting** - Text, JSON, and structured outputs
- 🔍 **Smart Error Handling** - Graceful failures with helpful messages
- 🧪 **Dry-Run Mode** - Preview commands before execution
- 📝 **Comprehensive Logging** - Track every stage of reconnaissance
- ⚡ **Batch Processing** - Scan multiple domains from a file
- 🎨 **Color-Coded Output** - Easy-to-read terminal feedback

## 🛠️ Installation

### Prerequisites

ReconChain requires the following tools from [ProjectDiscovery](https://github.com/projectdiscovery):

```bash
# Install Go (if not already installed)
wget https://go.dev/dl/go1.21.5.linux-amd64.tar.gz
sudo tar -C /usr/local -xzf go1.21.5.linux-amd64.tar.gz
export PATH=$PATH:/usr/local/go/bin

# Install required tools
go install -v github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
go install -v github.com/projectdiscovery/dnsx/cmd/dnsx@latest
go install -v github.com/projectdiscovery/naabu/v2/cmd/naabu@latest
go install -v github.com/projectdiscovery/httpx/cmd/httpx@latest
go install -v github.com/projectdiscovery/katana/cmd/katana@latest

# Add Go bin to PATH
export PATH=$PATH:~/go/bin
```

### Install ReconChain

```bash
# Clone the repository
git clone https://github.com/adilaxmdv/ReconChain
cd reconchain

# Make executable
chmod +x reconchain.sh

# Optional: Create symlink for system-wide access
sudo ln -s $(pwd)/reconchain.sh /usr/local/bin/reconchain
```

## 🚀 Usage

### Basic Syntax

```bash
./reconchain.sh [OPTIONS]
```

### Options

| Option | Description | Example |
|--------|-------------|---------|
| `-d, --domain` | Target domain | `-d example.com` |
| `-f, --file` | File with domains (one per line) | `-f targets.txt` |
| `-o, --output` | Output directory | `-o my_scan_results` |
| `-p, --proxy` | BurpSuite proxy address | `-p 127.0.0.1:8080` |
| `-P, --ports` | Ports to scan | `-P "80,443,8080,8443"` |
| `--dry-run` | Show commands without executing | `--dry-run` |
| `-h, --help` | Display help message | `-h` |

## 📚 Examples

### Basic Reconnaissance

```bash
# Simple domain scan
./reconchain.sh -d example.com
```

### With BurpSuite Integration

```bash
# Route all HTTP traffic through BurpSuite proxy
./reconchain.sh -d example.com -p 127.0.0.1:8080
```

### Batch Processing

```bash
# Scan multiple domains from a file
./reconchain.sh -f domains.txt -o batch_results
```

### Custom Port Scanning

```bash
# Scan specific ports
./reconchain.sh -d example.com -P "80,443,3000,5000,8000,8080,8443"
```

### Preview Mode

```bash
# See what commands will run without executing
./reconchain.sh -d example.com --dry-run
```

### Complete Example

```bash
# Full reconnaissance with custom output and proxy
./reconchain.sh \
  -d bugcrowd.com \
  -o bugcrowd_scan_2024 \
  -p 127.0.0.1:8080 \
  -P "80,443,8080,8443,3000"
```

## 📂 Output Structure

ReconChain creates a structured directory with all results:

```
recon_results_20240120_153045/
├── subfinder.txt          # Discovered subdomains
├── dnsx.txt              # Resolved live hosts
├── naabu.txt             # Open ports (host:port)
├── httpx.txt             # Live HTTP services (URLs)
├── katana.txt            # Crawled endpoints & parameters
├── summary.txt           # Human-readable summary
├── summary.json          # Structured JSON report
└── urls_for_burp.txt     # Combined URLs for BurpSuite import
```

### Example Summary Output

```
============================================
Reconnaissance Summary
Date: Thu Jan 20 15:32:45 UTC 2024
Target: example.com
============================================

Subdomains found: 47
Live hosts: 42
Open ports: 38
Live HTTP services: 35
Crawled URLs: 1,247

============================================
```

## 🎯 BurpSuite Integration

ReconChain offers two methods for BurpSuite integration:

### Method 1: Proxy Mode (Recommended)

Automatically routes all HTTP traffic through BurpSuite:

```bash
# 1. Start BurpSuite and enable proxy (default: 127.0.0.1:8080)
# 2. Run ReconChain with proxy flag
./reconchain.sh -d example.com -p 127.0.0.1:8080

# 3. Check BurpSuite > Proxy > HTTP History
# All requests from httpx and katana will appear automatically
```

### Method 2: URL Import

Import discovered URLs manually into BurpSuite:

```bash
# 1. Run reconnaissance
./reconchain.sh -d example.com

# 2. Import the generated file into BurpSuite
# Target > Site map > Right-click > "Paste URL"
# Paste contents from: urls_for_burp.txt
```

## 🔧 Workflow

### Typical Reconnaissance Workflow

```bash
# Step 1: Run full reconnaissance
./reconchain.sh -d target.com -p 127.0.0.1:8080 -o target_recon

# Step 2: Review results
cat target_recon/summary.txt

# Step 3: Open BurpSuite and check HTTP History
# All discovered endpoints are already loaded

# Step 4: Begin manual testing
# Use Burp's Scanner, Intruder, or Repeater on discovered endpoints
```

## 🎓 Educational Use

ReconChain is designed for cybersecurity education and authorized testing:

- ✅ **Reconnaissance only** - No exploitation or attacks
- ✅ **Permission required** - Only scan authorized targets
- ✅ **Learning focused** - Understand each tool's role
- ✅ **Bug bounty ready** - Perfect for responsible disclosure programs

### What Each Tool Does

| Tool | Purpose | Output |
|------|---------|--------|
| **subfinder** | Passive subdomain enumeration | `app.example.com`, `api.example.com` |
| **dnsx** | DNS resolution & validation | Filters out dead/unresolved domains |
| **naabu** | Fast port scanning | `example.com:443`, `api.example.com:8080` |
| **httpx** | HTTP service probing | `https://example.com`, `http://api.example.com:8080` |
| **katana** | Web crawling & endpoint discovery | URLs, parameters, forms, endpoints |

## ⚠️ Legal Disclaimer

**IMPORTANT**: This tool is for **authorized security testing only**.

- ✅ Only scan domains you own or have explicit permission to test
- ✅ Respect bug bounty program rules and scope
- ✅ Comply with local laws and regulations
- ❌ Unauthorized scanning may be illegal

**The authors assume no liability for misuse of this tool.**

## 🤝 Contributing

Contributions are welcome! Here's how you can help:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Ideas for Contributions

- Additional tool integrations
- Enhanced reporting formats
- Database storage for results
- Notification support (Slack, Discord)
- Web-based dashboard

## 📋 Troubleshooting

### Tools Not Found

```bash
# Ensure Go bin is in your PATH
export PATH=$PATH:~/go/bin

# Verify installations
which subfinder dnsx naabu httpx katana
```

### Permission Denied

```bash
# Make script executable
chmod +x reconchain.sh
```

### BurpSuite Proxy Issues

```bash
# Verify BurpSuite proxy settings
# Proxy > Options > Proxy Listeners
# Ensure listener is running on 127.0.0.1:8080

# Test connectivity
curl -x http://127.0.0.1:8080 http://example.com
```

### Rate Limiting

Some tools may encounter rate limits. Consider:
- Using API keys (subfinder supports multiple APIs)
- Adding delays between scans
- Using VPN or rotating proxies (with permission)

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [ProjectDiscovery](https://github.com/projectdiscovery) for amazing security tools
- The bug bounty and InfoSec community
- All contributors and testers

## 📞 Contact


- **Mail** : adil.ahmadzada@proton.me

---


**Made with ❤️ for the InfoSec Community**

⭐ Star this repo if you find it useful! ⭐

