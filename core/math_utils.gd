extends RefCounted
class_name MathUtils

# Compact number suffixes (10^3 steps)
static var COMPACT_SUFFIXES: Array[String] = [
	"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc",
	"UDc", "DDc", "TDc", "QaDc", "QiDc", "SxDc", "SpDc", "OcDc", "NoDc", "Vg",
	"UVg", "DVg", "TVg", "QaVg", "QiVg", "SxVg", "SpVg", "OcVg", "NoVg", "Tg"
]

# German suffixes for localization
static var COMPACT_SUFFIXES_DE: Array[String] = [
	"", "Tsd.", "Mio.", "Mrd.", "Bio.", "Bil.", "Tril.", "Quadr.", "Quint.", "Sext.", "Sept.", "Okt.",
	"Non.", "Dez.", "Undez.", "Dodez.", "Tredez.", "Quattuordez.", "Quindez.", "Sexdez.", "Septendez.", "Oktodez.", "Novemdez.", "Vigint.",
	"Unvigint.", "Duovigint.", "Trevigint.", "Quattuorvigint.", "Quinvigint.", "Sexvigint.", "Septenvigint.", "Oktovigint.", "Novemvigint.", "Trigint."
]

static func is_finite(value: float) -> bool:
	return not (value != value or value == INF or value == -INF)

static func safe_add(a: float, b: float) -> float:
	var result = a + b
	if not is_finite(result):
		return clamp(result, -1e308, 1e308)
	return result

static func safe_sub(a: float, b: float) -> float:
	var result = a - b
	if not is_finite(result):
		return clamp(result, -1e308, 1e308)
	return result

static func safe_mul(a: float, b: float) -> float:
	if a == 0.0 or b == 0.0:
		return 0.0
	var result = a * b
	if not is_finite(result):
		return sign(a) * sign(b) * 1e308
	return result

static func safe_div(a: float, b: float) -> float:
	if b == 0.0:
		return INF * sign(a)
	var result = a / b
	if not is_finite(result):
		return sign(a) * sign(b) * 1e308
	return result

static func safe_pow(base: float, exp: float) -> float:
	if base == 0.0:
		return 0.0
	if base < 0.0 and exp != int(exp):
		return NAN
	var result = pow(base, exp)
	if not is_finite(result):
		return 1e308 * sign(base)
	return result

static func safe_log(value: float) -> float:
	if value <= 0.0:
		return -INF
	return log(value)

static func clamp(value: float, min_val: float, max_val: float) -> float:
	if value < min_val: return min_val
	if value > max_val: return max_val
	return value

static func lerp(a: float, b: float, t: float) -> float:
	return a + (b - a) * clamp(t, 0.0, 1.0)

static func format_number(value: float, precision: int = 2, german: bool = true) -> String:
	if not is_finite(value):
		if value == INF: return "∞"
		if value == -INF: return "-∞"
		return "NaN"
	
	if value < 0.0:
		return "-" + format_number(-value, precision, german)
	
	if value < 1000.0:
		if value == int(value):
			return str(int(value))
		return str(value).rstrip('0').rstrip('.')
	
	if value < 1e15:
		return _format_compact(value, precision, german)
	
	return _format_scientific(value, precision, german)

static func _format_compact(value: float, precision: int, german: bool) -> String:
	var suffixes = COMPACT_SUFFIXES_DE if german else COMPACT_SUFFIXES
	var magnitude = int(floor(log10(value) / 3.0))
	magnitude = clamp(magnitude, 0, suffixes.size() - 1)
	
	var divisor = pow(10.0, magnitude * 3)
	var shortened = value / divisor
	
	var format_str = "%." + str(precision) + "f"
	var formatted = format_str % shortened
	
	# Remove trailing zeros
	formatted = formatted.rstrip('0').rstrip('.')
	
	var suffix = suffixes[magnitude]
	if suffix != "":
		return formatted + " " + suffix
	return formatted

static func _format_scientific(value: float, precision: int, german: bool) -> String:
	var exponent = int(floor(log10(value)))
	var mantissa = value / pow(10.0, exponent)
	
	var format_str = "%." + str(precision) + "f"
	var formatted = format_str % mantissa
	formatted = formatted.rstrip('0').rstrip('.')
	
	if german:
		return formatted + " × 10^" + str(exponent)
	return formatted + "e" + str(exponent)

static func format_rate(value: float, precision: int = 2, german: bool = true) -> String:
	return format_number(value, precision, german) + ("/s" if not german else "/s")

static func format_percentage(value: float, precision: int = 1, german: bool = true) -> String:
	var pct = value * 100.0
	var format_str = "%." + str(precision) + "f"
	var formatted = format_str % pct
	formatted = formatted.rstrip('0').rstrip('.')
	return formatted + (" %" if german else "%")

static func format_time(seconds: float, german: bool = true) -> String:
	if seconds < 0: return "∞"
	if seconds < 60: return str(int(seconds)) + ("s" if not german else "s")
	if seconds < 3600: return str(int(seconds / 60)) + ("m" if not german else "m")
	if seconds < 86400: return str(int(seconds / 3600)) + ("h" if not german else "h")
	if seconds < 604800: return str(int(seconds / 86400)) + ("d" if not german else "d")
	return str(int(seconds / 604800)) + ("w" if not german else "w")

static func parse_number(text: String) -> float:
	text = text.trim().replace(",", "").replace(" ", "").replace(".", "")
	# Handle suffixes
	var multipliers = {
		"k": 1e3, "m": 1e6, "b": 1e9, "t": 1e12,
		"tsd": 1e3, "mio": 1e6, "mrd": 1e9, "bio": 1e12
	}
	text_lower = text.to_lower()
	for suffix in multipliers:
		if text_lower.ends_with(suffix):
			var num_part = text_lower[:-suffix.length()]
			return float(num_part) * multipliers[suffix]
	return float(text)

static func calculate_cost_growth(base_cost: float, level: int, growth_rate: float, custom_curve: Array[float] = []) -> float:
	if custom_curve.size() > 0 and level < custom_curve.size():
		return base_cost * custom_curve[level]
	return base_cost * pow(growth_rate, level)

static func calculate_total_cost(base_cost: float, current_level: int, amount: int, growth_rate: float, custom_curve: Array[float] = []) -> float:
	var total = 0.0
	for i in range(amount):
		total += calculate_cost_growth(base_cost, current_level + i, growth_rate, custom_curve)
	return total

static func max_affordable_level(base_cost: float, current_level: int, resources: float, growth_rate: float, custom_curve: Array[float] = []) -> int:
	var level = current_level
	var spent = 0.0
	while true:
		var cost = calculate_cost_growth(base_cost, level, growth_rate, custom_curve)
		if spent + cost > resources:
			break
		spent += cost
		level += 1
		if level > 1000000:  # Safety cap
			break
	return level - current_level

static func sum_geometric_series(a: float, r: float, n: int) -> float:
	if n <= 0: return 0.0
	if abs(r - 1.0) < 0.0001:
		return a * n
	return a * (1.0 - pow(r, n)) / (1.0 - r)