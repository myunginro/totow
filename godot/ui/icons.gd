## Hand-inked line icons, drawn here as SVG and rasterised once: the menus, map toggles and controls, so that none
## of them has to borrow a resource icon. 64x64 grid, ink line with one watercolour wash.
extends RefCounted

const INK := "#1c1a19"
const PX := 96

## name: [wash colour, wash shapes, ink shapes]
const SHAPES := {
	"m_goods": ["#c8972f", '<path d="M10 26L54 24L52 54L13 55Z"/>',
		'<path d="M10 26L54 24L52 54L13 55ZM10 26L19 13L47 12L54 24M19 13L22 25M47 12L43 24M12 39L53 38M25 26L26 54M40 25L40 54"/>'],
	"m_nations": ["#3f5f86", '<circle cx="28" cy="36" r="19"/>',
		'<circle cx="28" cy="36" r="20"/><path d="M8 36H48M28 16C16 26 16 46 28 56M28 16C40 26 40 46 28 56M46 30L47 5M47 6C53 3 55 10 61 7L60 19C55 22 52 15 46 19"/>'],
	"m_estates": ["#6e7d45", '<path d="M19 55C19 41 45 41 45 55Z"/><circle cx="32" cy="28" r="8"/>',
		'<circle cx="32" cy="27" r="9"/><path d="M19 56C19 39 45 39 45 56ZM15 30A7 7 0 1 1 22 38M49 30A7 7 0 1 0 42 38M4 53C4 43 12 39 20 41M60 53C60 43 52 39 44 41M27 17L29 10L32 15L35 10L37 17Z"/>'],
	"m_bazaar": ["#b4453a", '<path d="M8 26L14 10H50L56 26Z"/>',
		'<path d="M8 26L14 10L50 9L56 26M8 26C8 34 20 34 20 26C20 34 32 34 32 26C32 34 44 34 44 26C44 34 56 34 56 26M22 10L20 25M32 10V25M42 10L44 25M13 32L12 56M51 32L52 56M8 56H57M13 45H51"/>'],
	"m_veil": ["#72589a", '<path d="M8 10C16 24 14 42 8 54L22 52C20 38 24 20 30 10ZM56 10C48 24 50 42 56 54L42 52C44 38 40 20 34 10Z"/>',
		'<path d="M5 9C20 12 44 12 59 9M8 10C16 24 14 42 8 55M56 10C48 24 50 42 56 55M22 12C24 24 18 36 20 54M42 12C40 24 46 36 44 54M22 33C27 25 37 25 42 33C37 41 27 41 22 33Z"/><circle cx="32" cy="33" r="3.5"/>'],
	"m_score": ["#c8972f", '<path d="M23 30H41V56H23ZM6 40H23V56H6ZM41 45H58V56H41Z"/>',
		'<path d="M23 56V30H41V56M23 40H6V56M41 45H58V56M3 56H61M32 6L35 13L42 14L37 19L38 25L32 22L26 25L27 19L22 14L29 13Z"/>'],
	"m_log": ["#8a6648", '<path d="M6 46C14 40 26 40 32 46C38 40 50 40 58 46L58 56C50 50 38 50 32 56C26 50 14 50 6 56Z"/>',
		'<path d="M6 24C14 19 26 19 32 25C36 21 40 20 45 20M6 24V55C14 50 26 50 32 56C38 50 50 50 58 55V30M32 25V56M11 33L26 32M11 40L26 39M38 34L46 33M38 41L52 40M38 36C40 20 50 8 60 5C60 18 52 30 40 33M38 36L52 16"/>'],
	"m_fog": ["#8c929c", '<path d="M17 42C6 42 6 28 17 28C16 14 37 10 41 23C55 18 62 42 46 42Z"/>',
		'<path d="M17 42C6 42 6 28 17 28C16 14 37 10 41 23C55 18 62 42 46 42ZM12 49H40M46 49H54M20 56H52"/>'],
	"m_yield": ["#e2c272", '<path d="M32 4L56 18V46L32 60L8 46V18Z"/>',
		'<path d="M32 4L56 18V46L32 60L8 46V18ZM32 50V26M32 34C24 34 22 26 22 22C28 22 32 27 32 34C32 27 36 22 42 22C42 26 40 34 32 34M32 45C24 45 22 37 22 33C28 33 32 38 32 45C32 38 36 33 42 33C42 37 40 45 32 45M32 26C28 22 29 16 32 13C35 16 36 22 32 26M24 51H40"/>'],
	"m_relief": ["#8a6648", '<path d="M4 52L23 18L34 36L43 26L60 52Z"/>',
		'<path d="M4 52L23 18L34 36L43 26L60 52ZM17 29L22 32L25 28L29 30M39 31L43 34L47 31M8 58H56"/>'],
	"m_bird": ["#3f5f86", '<circle cx="32" cy="32" r="23"/>',
		'<circle cx="32" cy="32" r="24"/><path d="M32 15L38 32L32 49L26 32ZM26 32H38M32 2V8M32 56V62M2 32H8M56 32H62"/>'],
	"m_war": ["#b4453a", '<path d="M10 8L20 10L46 40L40 46L10 18ZM54 8L44 10L18 40L24 46L54 18Z"/>',
		'<path d="M10 8L20 10L46 40M10 8L12 18L40 46M54 8L44 10L18 40M54 8L52 18L24 46M13 39L26 52M51 39L38 52M19 46L10 55M45 46L54 55"/>'],
	"m_ally": ["#3f5f86", '<circle cx="24" cy="32" r="15"/><circle cx="40" cy="32" r="15"/>',
		'<circle cx="24" cy="32" r="16"/><circle cx="40" cy="32" r="16"/>'],
	"m_spy": ["#8c929c", '<path d="M12 27C18 8 46 8 52 27Z"/>',
		'<path d="M4 28C20 33 44 33 60 28M13 28C16 6 48 6 51 28M17 21C27 25 37 25 47 21M19 35C17 49 24 57 32 57C40 57 47 49 45 35M22 41H30M34 41H42M30 41C31 39 33 39 34 41"/>'],
	"m_road": ["#8a6648", '<path d="M22 6H42L56 58H8Z"/>',
		'<path d="M22 6L8 58M42 6L56 58M32 9V17M32 26V36M32 45V55"/>'],
	"s_men": ["#8a6648", '<path d="M16 56C16 36 48 36 48 56Z"/>',
		'<path d="M14 57C14 35 50 35 50 57ZM22 24C22 38 42 38 42 24M15 24C19 21 45 21 49 24M20 22C20 8 44 8 44 22"/>'],
	"s_power": ["#b4453a", '<path d="M38 26L56 6L58 8L42 30Z"/>',
		'<path d="M8 6L44 44M12 6L46 40M8 6V11M56 6L20 44M52 6L18 40M56 6V11M38 48L50 36M14 36L26 48M46 44L56 56M18 44L8 56"/>'],
	"s_move": ["#6e7d45", '<path d="M22 8H40V34L56 42V54H22Z"/>',
		'<path d="M22 8H40V33C46 40 57 38 57 53H20C18 40 24 28 22 8ZM20 47H57M32 33L40 30M33 26L40 23M4 20H14M2 32H15M6 44H14"/>'],
	"s_sight": ["#3f5f86", '<circle cx="32" cy="32" r="10"/>',
		'<path d="M4 32C16 12 48 12 60 32C48 52 16 52 4 32Z"/><circle cx="32" cy="32" r="10"/><circle cx="32" cy="32" r="3"/>'],
	"s_siege": ["#8c929c", '<path d="M10 58V20H34V58Z"/>',
		'<path d="M10 58V14H16V20H20V14H25V20H29V14H35V30L30 36L36 42L31 50L35 58ZM42 50L58 58M44 40L59 38M42 30L55 20"/>'],
	"s_width": ["#3f5f86", '<path d="M8 24H22V42H8ZM25 24H39V42H25ZM42 24H56V42H42Z"/>',
		'<path d="M8 24H22V40H8ZM25 24H39V40H25ZM42 24H56V40H42ZM6 52H58M6 52L12 47M6 52L12 57M58 52L52 47M58 52L52 57"/>'],
	"s_dug": ["#8a6648", '<path d="M4 58C10 40 26 40 34 58Z"/>',
		'<path d="M58 6L34 34M52 5L60 12M36 28C28 28 22 36 20 46C30 45 38 40 40 32ZM4 58C8 50 14 48 20 49M4 58H50"/>'],
	"s_guns": ["#8c929c", '<path d="M16 30L52 14L56 22L22 42Z"/>',
		'<path d="M14 30L52 12L57 22L22 43ZM52 12L57 22M10 32L18 44"/><circle cx="24" cy="46" r="11"/><circle cx="24" cy="46" r="3"/>'],
	"s_hull": ["#8c929c", '<path d="M10 10L32 5L54 10V32C54 46 44 54 32 60C20 54 10 46 10 32Z"/>',
		'<path d="M10 10C20 11 28 9 32 5C36 9 44 11 54 10V32C54 46 44 54 32 60C20 54 10 46 10 32ZM32 6V59M11 30H53"/>'],
	"s_carry": ["#c8972f", '<path d="M8 20H56V54H8Z"/>',
		'<path d="M8 20H56V54H8ZM8 20L56 54M56 20L8 54M22 20V11H42V20"/>'],
	"s_unrest": ["#b4453a", '<path d="M32 60C16 60 12 46 18 36C20 42 24 42 25 38C22 26 30 14 38 6C36 18 50 26 50 42C50 54 42 60 32 60Z"/>',
		'<path d="M32 60C16 60 12 46 18 36C20 42 24 42 25 38C22 26 30 14 38 6C36 18 50 26 50 42C50 54 42 60 32 60ZM32 60C26 54 28 46 34 40C34 46 42 50 38 58"/>'],
	"s_eat": ["#c8972f", '<path d="M14 58C10 40 16 24 32 22C48 24 54 40 50 58Z"/>',
		'<path d="M16 58C8 42 16 27 28 23H36C48 27 56 42 48 58ZM28 23L22 10L32 14L42 10L36 23M26 23H38M32 34V50M32 40L26 35M32 40L38 35M32 48L26 43M32 48L38 43"/>'],
	"m_menu": ["#8c929c", '<path d="M50.4 27.4L58.7 27.8L58.7 36.2L50.4 36.6L48.3 41.8L53.8 47.9L47.9 53.8L41.8 48.3L36.6 50.4L36.2 58.7L27.8 58.7L27.4 50.4L22.2 48.3L16.1 53.8L10.2 47.9L15.7 41.8L13.6 36.6L5.3 36.2L5.3 27.8L13.6 27.4L15.7 22.2L10.2 16.1L16.1 10.2L22.2 15.7L27.4 13.6L27.8 5.3L36.2 5.3L36.6 13.6L41.8 15.7L47.9 10.2L53.8 16.1L48.3 22.2Z"/>',
		'<path d="M50.4 27.4L58.7 27.8L58.7 36.2L50.4 36.6L48.3 41.8L53.8 47.9L47.9 53.8L41.8 48.3L36.6 50.4L36.2 58.7L27.8 58.7L27.4 50.4L22.2 48.3L16.1 53.8L10.2 47.9L15.7 41.8L13.6 36.6L5.3 36.2L5.3 27.8L13.6 27.4L15.7 22.2L10.2 16.1L16.1 10.2L22.2 15.7L27.4 13.6L27.8 5.3L36.2 5.3L36.6 13.6L41.8 15.7L47.9 10.2L53.8 16.1L48.3 22.2Z"/><circle cx="32" cy="32" r="8"/>'],
	"m_play": ["#f7f6f2", '<path d="M18 10L52 32L18 54Z"/>',
		'<path d="M18 10L53 32L18 55Z"/>'],
	"m_save": ["#3f5f86", '<path d="M8 40H18V46H46V40H56V56H8Z"/>',
		'<path d="M8 40H18V46H46V40H56V57H8ZM32 6V36M20 25L32 37L44 25"/>'],
	"m_load": ["#6e7d45", '<path d="M8 40H18V46H46V40H56V56H8Z"/>',
		'<path d="M8 40H18V46H46V40H56V57H8ZM32 37V7M20 19L32 7L44 19"/>'],
	"m_play_set": ["#c8972f", '<path d="M22 56C22 46 28 42 27 30H37C36 42 42 46 42 56Z"/>',
		'<circle cx="32" cy="17" r="10"/><path d="M22 28H42M27 29C28 42 22 46 20 56H44C42 46 36 42 37 29M16 57H48"/>'],
	"m_screen": ["#6e7d45", '<path d="M10 46L24 28L34 40L42 32L54 46Z"/>',
		'<path d="M6 10H58V50H6ZM10 46L24 27L35 41L42 32L54 46M22 58H42M32 50V58"/><circle cx="44" cy="20" r="5"/>'],
	"m_audio": ["#c8972f", '<path d="M10 24H20L38 10V54L20 40H10Z"/>',
		'<path d="M9 24H20L38 9V55L20 40H9ZM45 22C50 28 50 36 45 42M52 15C61 25 61 39 52 49"/>'],
	"m_music": ["#72589a", '<circle cx="17" cy="48" r="9"/><circle cx="45" cy="42" r="9"/>',
		'<circle cx="17" cy="48" r="9"/><circle cx="45" cy="42" r="9"/><path d="M26 48V14L54 8V42M26 23L54 17"/>'],
	"m_sfx": ["#b4453a", '<path d="M14 46C20 40 16 16 32 14C48 16 44 40 50 46Z"/>',
		'<path d="M11 47C20 40 15 15 32 14C49 15 44 40 53 47ZM27 54C29 58 35 58 37 54M32 7V14"/>'],
	"m_home": ["#8a6648", '<path d="M14 30V56H50V30L32 14Z"/>',
		'<path d="M6 32L32 9L58 32M14 27V56H50V27M27 56V40H37V56"/>'],
	"m_quit": ["#b4453a", '<path d="M10 8H36V56H10Z"/>',
		'<path d="M36 20V8H10V56H36V44M25 32H58M47 21L58 32L47 43"/>'],
	"m_bin": ["#8c929c", '<path d="M16 20H48L44 56H20Z"/>',
		'<path d="M16 19L20 56H44L48 19M10 18H54M24 18V9H40V18M27 27L28 48M37 27L36 48"/>'],
	"c_off": ["#f7f6f2", '<path d="M12 12H52V52H12Z"/>', '<path d="M11 12L53 11L52 53L12 52Z"/>'],
	"c_on": ["#b7c7d8", '<path d="M12 12H52V52H12Z"/>', '<path d="M11 12L53 11L52 53L12 52ZM19 31L29 42L48 14"/>'],
	"c_down": ["#f7f6f2", '', '<path d="M14 24L32 42L50 24"/>'],
	"c_updown": ["#f7f6f2", '', '<path d="M18 25L32 10L46 25M18 39L32 54L46 39"/>'],
	"c_knob": ["#f7f6f2", '<path d="M32 6L54 32L32 58L10 32Z"/>', '<path d="M32 6L54 32L32 58L10 32ZM32 22V42"/>'],
}

static var _tex := {}


static func has(name: String) -> bool:
	return SHAPES.has(name)


static func tex(name: String, px: int = PX) -> Texture2D:
	var key := "%s@%d" % [name, px]
	if not _tex.has(key):
		var s: Array = SHAPES[name]
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">' \
			+ '<g fill="%s" fill-opacity="0.45" transform="translate(1.5 1)">%s</g>' % [s[0], s[1]] \
			+ '<g fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % [INK, "5" if px < 40 else "3.4", s[2]]
		var img := Image.new()
		img.load_svg_from_string(svg, px / 64.0)
		img.generate_mipmaps()
		_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key]
