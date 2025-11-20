#!/bin/bash

# ============================================================================
# Reconnaissance Chain Script
# Chains: subfinder → dnsx → naabu → httpx → katana
# Purpose: Subdomain discovery, port scanning, URL enumeration for BurpSuite
# ============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
OUTPUT_DIR="recon_results_$(date +%Y%m%d_%H%M%S)"
BURP_PROXY=""
DRY_RUN=false
INPUT_FILE=""
DOMAIN=""
PORTS="80,443,8080,8443,8000,8888,3000,5000"

# Tool names
TOOLS=("subfinder" "dnsx" "naabu" "httpx" "katana")

# ============================================================================
# Helper Functions
# ============================================================================

print_banner() {
    echo -e "${BLUE}"
    echo "=========================================="
    echo "   Reconnaissance Chain Script"
    echo "   subfinder → dnsx → naabu → httpx → katana"
    echo "=========================================="
    echo -e "${NC}"
}

print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[i]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_step() {
    echo -e "\n${GREEN}[STEP]${NC} $1\n"
}

usage() {
    cat << EOF
Usage: $0 [OPTIONS]

OPTIONS:
    -d, --domain DOMAIN          Target domain (e.g., example.com)
    -f, --file FILE              File containing domains (one per line)
    -o, --output DIR             Output directory (default: recon_results_TIMESTAMP)
    -p, --proxy PROXY            BurpSuite proxy (e.g., 127.0.0.1:8080)
    -P, --ports PORTS            Ports to scan (default: 80,443,8080,8443,8000,8888,3000,5000)
    --dry-run                    Show commands without executing
    -h, --help                   Display this help message

EXAMPLES:
    $0 -d example.com
    $0 -d example.com -p 127.0.0.1:8080
    $0 -f domains.txt -o results
    $0 -d example.com --dry-run

EOF
    exit 0
}

check_tools() {
    print_step "Checking required tools..."
    local missing_tools=()
    
    for tool in "${TOOLS[@]}"; do
        if command -v "$tool" &> /dev/null; then
            print_success "$tool is installed"
        else
            print_error "$tool is NOT installed"
            missing_tools+=("$tool")
        fi
    done
    
    if [ ${#missing_tools[@]} -gt 0 ]; then
        print_error "Missing tools: ${missing_tools[*]}"
        print_info "Please install missing tools before running this script."
        print_info "Installation guide: https://github.com/projectdiscovery"
        exit 1
    fi
    
    print_success "All required tools are installed!"
}

execute_command() {
    local cmd="$1"
    local desc="$2"
    
    print_info "Running: $desc"
    print_info "Command: $cmd"
    
    if [ "$DRY_RUN" = true ]; then
        print_warning "DRY RUN - Command not executed"
        return 0
    fi
    
    if eval "$cmd"; then
        print_success "$desc completed successfully"
        return 0
    else
        print_error "$desc failed"
        return 1
    fi
}

run_subfinder() {
    local domain="$1"
    local output="$OUTPUT_DIR/subfinder.txt"
    
    print_step "Running subfinder - Subdomain Discovery"
    
    local cmd="subfinder -d '$domain' -silent -o '$output'"
    
    if execute_command "$cmd" "Subfinder"; then
        if [ "$DRY_RUN" = false ]; then
            local count=$(wc -l < "$output" 2>/dev/null || echo 0)
            print_success "Found $count subdomains"
            print_info "Results saved to: $output"
        fi
    fi
}

run_dnsx() {
    local input="$OUTPUT_DIR/subfinder.txt"
    local output="$OUTPUT_DIR/dnsx.txt"
    
    print_step "Running dnsx - DNS Resolution"
    
    if [ ! -f "$input" ]; then
        print_error "Input file not found: $input"
        return 1
    fi
    
    local cmd="cat '$input' | dnsx -silent -o '$output'"
    
    if execute_command "$cmd" "dnsx"; then
        if [ "$DRY_RUN" = false ]; then
            local count=$(wc -l < "$output" 2>/dev/null || echo 0)
            print_success "Resolved $count live hosts"
            print_info "Results saved to: $output"
        fi
    fi
}

run_naabu() {
    local input="$OUTPUT_DIR/dnsx.txt"
    local output="$OUTPUT_DIR/naabu.txt"
    
    print_step "Running naabu - Port Scanning"
    
    if [ ! -f "$input" ]; then
        print_error "Input file not found: $input"
        return 1
    fi
    
    local cmd="naabu -list '$input' -p '$PORTS' -silent -o '$output'"
    
    if execute_command "$cmd" "naabu"; then
        if [ "$DRY_RUN" = false ]; then
            local count=$(wc -l < "$output" 2>/dev/null || echo 0)
            print_success "Found $count open ports"
            print_info "Results saved to: $output"
        fi
    fi
}

run_httpx() {
    local input="$OUTPUT_DIR/naabu.txt"
    local output="$OUTPUT_DIR/httpx.txt"
    
    print_step "Running httpx - HTTP Probing"
    
    if [ ! -f "$input" ]; then
        print_error "Input file not found: $input"
        return 1
    fi
    
    local proxy_flag=""
    if [ -n "$BURP_PROXY" ]; then
        proxy_flag="-http-proxy http://$BURP_PROXY"
        print_info "Using BurpSuite proxy: $BURP_PROXY"
    fi
    
    local cmd="cat '$input' | httpx -silent $proxy_flag -o '$output'"
    
    if execute_command "$cmd" "httpx"; then
        if [ "$DRY_RUN" = false ]; then
            local count=$(wc -l < "$output" 2>/dev/null || echo 0)
            print_success "Found $count live HTTP services"
            print_info "Results saved to: $output"
        fi
    fi
}

run_katana() {
    local input="$OUTPUT_DIR/httpx.txt"
    local output="$OUTPUT_DIR/katana.txt"
    
    print_step "Running katana - Web Crawling"
    
    if [ ! -f "$input" ]; then
        print_error "Input file not found: $input"
        return 1
    fi
    
    local proxy_flag=""
    if [ -n "$BURP_PROXY" ]; then
        proxy_flag="-proxy http://$BURP_PROXY"
        print_info "Using BurpSuite proxy: $BURP_PROXY"
    fi
    
    local cmd="cat '$input' | katana -silent $proxy_flag -o '$output'"
    
    if execute_command "$cmd" "katana"; then
        if [ "$DRY_RUN" = false ]; then
            local count=$(wc -l < "$output" 2>/dev/null || echo 0)
            print_success "Crawled $count URLs and endpoints"
            print_info "Results saved to: $output"
        fi
    fi
}

generate_summary() {
    print_step "Generating Summary Report"
    
    local summary="$OUTPUT_DIR/summary.txt"
    local json_summary="$OUTPUT_DIR/summary.json"
    local burp_import="$OUTPUT_DIR/urls_for_burp.txt"
    
    if [ "$DRY_RUN" = true ]; then
        print_warning "DRY RUN - Skipping summary generation"
        return
    fi
    
    # Text summary
    {
        echo "============================================"
        echo "Reconnaissance Summary"
        echo "Date: $(date)"
        echo "Target: $DOMAIN"
        echo "============================================"
        echo ""
        echo "Subdomains found: $(wc -l < "$OUTPUT_DIR/subfinder.txt" 2>/dev/null || echo 0)"
        echo "Live hosts: $(wc -l < "$OUTPUT_DIR/dnsx.txt" 2>/dev/null || echo 0)"
        echo "Open ports: $(wc -l < "$OUTPUT_DIR/naabu.txt" 2>/dev/null || echo 0)"
        echo "Live HTTP services: $(wc -l < "$OUTPUT_DIR/httpx.txt" 2>/dev/null || echo 0)"
        echo "Crawled URLs: $(wc -l < "$OUTPUT_DIR/katana.txt" 2>/dev/null || echo 0)"
        echo ""
        echo "============================================"
        echo "Files Generated:"
        echo "============================================"
        ls -lh "$OUTPUT_DIR"/*.txt 2>/dev/null || echo "No files generated"
    } > "$summary"
    
    print_success "Summary saved to: $summary"
    
    # JSON summary
    cat > "$json_summary" << EOF
{
  "scan_date": "$(date -Iseconds)",
  "target": "$DOMAIN",
  "results": {
    "subdomains_found": $(wc -l < "$OUTPUT_DIR/subfinder.txt" 2>/dev/null || echo 0),
    "live_hosts": $(wc -l < "$OUTPUT_DIR/dnsx.txt" 2>/dev/null || echo 0),
    "open_ports": $(wc -l < "$OUTPUT_DIR/naabu.txt" 2>/dev/null || echo 0),
    "live_http_services": $(wc -l < "$OUTPUT_DIR/httpx.txt" 2>/dev/null || echo 0),
    "crawled_urls": $(wc -l < "$OUTPUT_DIR/katana.txt" 2>/dev/null || echo 0)
  },
  "files": {
    "subdomains": "$OUTPUT_DIR/subfinder.txt",
    "resolved_hosts": "$OUTPUT_DIR/dnsx.txt",
    "open_ports": "$OUTPUT_DIR/naabu.txt",
    "live_services": "$OUTPUT_DIR/httpx.txt",
    "crawled_urls": "$OUTPUT_DIR/katana.txt"
  }
}
EOF
    
    print_success "JSON summary saved to: $json_summary"
    
    # BurpSuite import file (combine httpx and katana results)
    {
        [ -f "$OUTPUT_DIR/httpx.txt" ] && cat "$OUTPUT_DIR/httpx.txt"
        [ -f "$OUTPUT_DIR/katana.txt" ] && cat "$OUTPUT_DIR/katana.txt"
    } | sort -u > "$burp_import" 2>/dev/null
    
    print_success "BurpSuite import file saved to: $burp_import"
    print_info "Import this file into BurpSuite Target > Site Map"
    
    # Display summary
    cat "$summary"
}

process_domain() {
    local domain="$1"
    
    DOMAIN="$domain"
    print_info "Processing domain: $domain"
    
    run_subfinder "$domain"
    run_dnsx
    run_naabu
    run_httpx
    run_katana
    generate_summary
}

# ============================================================================
# Main Script
# ============================================================================

main() {
    print_banner
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -d|--domain)
                DOMAIN="$2"
                shift 2
                ;;
            -f|--file)
                INPUT_FILE="$2"
                shift 2
                ;;
            -o|--output)
                OUTPUT_DIR="$2"
                shift 2
                ;;
            -p|--proxy)
                BURP_PROXY="$2"
                shift 2
                ;;
            -P|--ports)
                PORTS="$2"
                shift 2
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            -h|--help)
                usage
                ;;
            *)
                print_error "Unknown option: $1"
                usage
                ;;
        esac
    done
    
    # Validate input
    if [ -z "$DOMAIN" ] && [ -z "$INPUT_FILE" ]; then
        print_error "Either -d/--domain or -f/--file must be specified"
        usage
    fi
    
    if [ -n "$DOMAIN" ] && [ -n "$INPUT_FILE" ]; then
        print_error "Cannot use both -d/--domain and -f/--file simultaneously"
        usage
    fi
    
    # Check tools
    check_tools
    
    # Create output directory
    if [ "$DRY_RUN" = false ]; then
        mkdir -p "$OUTPUT_DIR"
        print_success "Output directory created: $OUTPUT_DIR"
    else
        print_warning "DRY RUN MODE - No files will be created"
    fi
    
    # Process domain(s)
    if [ -n "$DOMAIN" ]; then
        process_domain "$DOMAIN"
    elif [ -n "$INPUT_FILE" ]; then
        if [ ! -f "$INPUT_FILE" ]; then
            print_error "Input file not found: $INPUT_FILE"
            exit 1
        fi
        
        print_info "Processing domains from file: $INPUT_FILE"
        
        while IFS= read -r domain; do
            # Skip empty lines and comments
            [[ -z "$domain" || "$domain" =~ ^[[:space:]]*# ]] && continue
            
            # Trim whitespace
            domain=$(echo "$domain" | xargs)
            
            process_domain "$domain"
        done < "$INPUT_FILE"
    fi
    
    print_success "Reconnaissance completed!"
    
    if [ -n "$BURP_PROXY" ]; then
        print_info "All HTTP traffic has been proxied through BurpSuite at $BURP_PROXY"
        print_info "Check BurpSuite HTTP History for captured requests"
    fi
}

# Run main function
main "$@"
