class_name LanCode
## 0.20.5 같은 와이파이 초대 코드: 방장 기기의 와이파이 주소를 짧은 숫자로.
## 192.168.A.B → A*256+B (예: 192.168.0.12 → "12", 192.168.1.23 → "279"). 다른 대역(10.x 등)은 주소 그대로.
## 손님은 코드(숫자만) 또는 주소(점 포함)를 넣는다.


## 이 기기의 와이파이 주소 (192.168 대역을 먼저). 없으면 ""
static func my_ip() -> String:
	if OS.has_feature("web"):
		return ""
	var best := ""
	for a: String in IP.get_local_addresses():
		if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		if a.begins_with("192.168."):
			return a
		if best == "" and (a.begins_with("10.") or _is_172(a)):
			best = a
	return best


static func _is_172(a: String) -> bool:
	if not a.begins_with("172."):
		return false
	var b := int(a.split(".")[1])
	return b >= 16 and b <= 31


static func code_for(ip: String) -> String:
	if ip.begins_with("192.168."):
		var p := ip.split(".")
		return str(int(p[2]) * 256 + int(p[3]))
	return ip


## 넣은 코드 → 주소 ("" = 잘못된 코드)
static func ip_for(code: String) -> String:
	var c := code.strip_edges()
	if c == "":
		return ""
	if c.contains("."):
		var p := c.split(".")
		if p.size() == 2:  # "1.23" → 192.168.1.23
			c = "192.168." + c
			p = c.split(".")
		if p.size() != 4:
			return ""
		for x in p:
			if not x.is_valid_int() or int(x) < 0 or int(x) > 255:
				return ""
		return c
	if not c.is_valid_int():
		return ""
	var n := int(c)
	if n < 1 or n > 65534:
		return ""
	return "192.168.%d.%d" % [n / 256, n % 256]


static func url_for(code: String, port: int = Net.LAN_PORT) -> String:
	var ip := ip_for(code)
	return "" if ip == "" else "ws://%s:%d" % [ip, port]


## 웹 페이지가 https면 ws:// 로 같은 와이파이 방에 붙을 수 없다 (브라우저가 막음)
static func web_blocked() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("location.protocol")) == "https:"
