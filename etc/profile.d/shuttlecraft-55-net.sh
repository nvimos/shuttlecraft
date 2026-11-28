# Shuttlecraft: network and TLS certificates.

[[ $- == *i* ]] || return 0

# The public IP: dig when there is one, else curl.
whatismyip() {
	local ip=
	command -v dig &>/dev/null && ip=$(dig +short myip.opendns.com @resolver1.opendns.com)
	[[ -n $ip ]] || ip=$(curl -s https://ifconfig.me)
	printf '%s\n' "$ip"
}
dig-terse() { dig +noall +answer "$@"; }             # answers only
# curl-check url: status, TLS verify result (0 = ok), total time and the final URL.
curl-check() {
	curl -sL -o /dev/null -w '%{response_code} %{ssl_verify_result} %{time_total}s %{url_effective}\n' "${1:?curl-check url}"
}

# openssl-fetch-cert host [port]: the server's certificate as text.
openssl-fetch-cert() {
	local h=${1:?openssl-fetch-cert host [port]}
	openssl s_client -servername "$h" -connect "$h:${2:-443}" </dev/null 2>/dev/null | openssl x509 -text
}
# openssl-examine-cert-summary file: subject, issuer, dates, serial, fingerprint.
openssl-examine-cert-summary() {
	openssl x509 -in "${1:?openssl-examine-cert-summary cert-file}" -noout -subject -issuer -dates -serial -fingerprint |
		sed 's/=/^/' | column -ts^
}
# openssl-check-https host [port]: the certificate chain the server sends, then subject, issuer
# and dates of each certificate in it.
openssl-check-https() {
	local h=${1:?openssl-check-https host [port]} chain cert= line
	chain=$(openssl s_client -showcerts -servername "$h" -connect "$h:${2:-443}" </dev/null 2>/dev/null |
		sed -n '/-----BEGIN/,/-----END/p')
	printf '%s\n\n' "$chain"
	while IFS= read -r line; do
		cert+=$line$'\n'
		if [[ $line == *'-----END'* ]]; then
			openssl x509 -noout -subject -issuer -dates <<< "$cert" 2>/dev/null
			echo '^'
			cert=
		fi
	done <<< "$chain" | sed 's/=/^/' | column -ts^
}
