# nftables、NAT 與 conntrack：驗證有狀態轉送：參考解答

在一次性 VM，以 root shell 執行以下腳本，先確認 f9* 名稱不存在；不動 host firewall。暫存 http server 僅提供空目錄。
~~~bash
set -eu
tmp=$(mktemp -d); mkdir "$tmp/www"; echo OK > "$tmp/www/index.html"
srv=
cleanup(){ if [ -n "$srv" ]; then kill "$srv" 2>/dev/null || true; wait "$srv" 2>/dev/null || true; fi
  for n in f9c f9r f9s; do ip netns del "$n" 2>/dev/null || true; done
  rm -rf "$tmp"
}
for n in f9c f9r f9s; do ip netns add "$n"; done
trap cleanup EXIT
ip link add f9c0 type veth peer name f9l
ip link add f9s0 type veth peer name f9r0
ip link set f9c0 netns f9c; ip link set f9l netns f9r
ip link set f9s0 netns f9s; ip link set f9r0 netns f9r
for row in 'f9c f9c0 192.0.2.2/24' 'f9r f9l 192.0.2.1/24' 'f9r f9r0 198.51.100.1/24' 'f9s f9s0 198.51.100.2/24'; do
  set -- $row; ip -n "$1" addr add "$3" dev "$2"; ip -n "$1" link set "$2" up
done
ip -n f9c route add default via 192.0.2.1
ip netns exec f9r sysctl -w net.ipv4.ip_forward=1
ip netns exec f9r nft -f - <<'NFT'
table inet lab {
  chain fwd {
    type filter hook forward priority filter; policy drop;
    ct state established,related counter accept
    iifname "f9l" oifname "f9r0" tcp dport 8080 ct state new counter accept
  }
}
table ip natlab {
  chain post {
    type nat hook postrouting priority srcnat; policy accept;
    oifname "f9r0" snat to 198.51.100.1
  }
}
NFT
ip netns exec f9s python3 -m http.server 8080 --bind 198.51.100.2 --directory "$tmp/www" >"$tmp/log" 2>&1 &
srv=$!
sleep 1
ip netns exec f9c curl --noproxy '*' --max-time 3 -sS http://198.51.100.2:8080/ | grep OK
cat "$tmp/log"
ip netns exec f9r nft list ruleset
ip netns exec f9r conntrack -L
ip netns exec f9r nft flush chain inet lab fwd
ip netns exec f9r nft 'add rule inet lab fwd ct state established,related counter accept'
if ip netns exec f9c curl --noproxy '*' --max-time 3 -sS http://198.51.100.2:8080/; then exit 1; fi
~~~
預期 log source 是 198.51.100.1（實際 source port 可改）；original tuple client→server，reply server→router SNAT IP。nft filter counters 反映過鏈行為；NAT chain 不會每包計數。可用 DNAT 做 inbound 轉送但與此任務的 outbound SNAT 不同。只移除自己的 namespace，避免影響 host。常見錯誤：忘 forwarding、漏 reply state、混淆 NAT/filter。
掌握檢查：1. NAT 不授權轉送。2. 不行，SYN-ACK 仍會被 drop。
驗證：參照 nft 官方語法；本環境無 nft/conntrack/特權，整個實驗未驗證。
