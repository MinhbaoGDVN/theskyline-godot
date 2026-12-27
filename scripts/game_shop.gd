# Ported from: src/game.rs (phần cửa hàng): struct Shop, ShopKind, shops, near_shop, buy, update_shop
class_name GameShop
extends RefCounted

enum ShopKind { AMMO, FOOD }


class Shop:
	var name: String = ""
	var pos: Vector3 = Vector3.ZERO
	var price: int = 0
	var kind: ShopKind = ShopKind.AMMO


## Hai cửa hàng: tạp hoá ở nông thôn và quán phở trên nóc toà cao nhất
static func shops(g: Game) -> Array:
	var pho_pos := Vector3.ZERO
	if not g.city.buildings.is_empty():
		var tallest: Building = null
		for b in g.city.buildings:
			if tallest == null or b.top >= tallest.top:
				tallest = b
		pho_pos = Vector3((tallest.min.x + tallest.max.x) * 0.5, tallest.top, (tallest.min.y + tallest.max.y) * 0.5)
	var s1 := Shop.new()
	s1.name = "Tạp hoá nông thôn"
	s1.pos = Vector3(520.0, 0.0, 300.0)
	s1.price = 5000
	s1.kind = ShopKind.AMMO
	var s2 := Shop.new()
	s2.name = "Quán phở đỉnh Skyline"
	s2.pos = pho_pos
	s2.price = 900000
	s2.kind = ShopKind.FOOD
	return [s1, s2]


## Chỉ số cửa hàng gần người chơi (trong 4 m), hoặc -1
static func near_shop(g: Game) -> int:
	var p := g.player.pos
	var list := shops(g)
	for i in range(list.size()):
		var s: Shop = list[i]
		if Vector2(s.pos.x - p.x, s.pos.z - p.z).length() < 4.0 and absf(p.y - s.pos.y) < 3.0:
			return i
	return -1


static func buy(g: Game, s: Shop) -> void:
	if g.player.money < s.price:
		g.notify("Không đủ tiền", 2.0)
		return
	match s.kind:
		ShopKind.AMMO:
			if g.ammo >= Game.MAG:
				g.notify("Băng đạn đã đầy", 2.0)
				return
			g.player.money -= s.price
			g.ammo = Game.MAG
			g.reload_t = 0.0
			g.notify("Đã mua băng đạn đầy (-5 000 $)", 2.0)
		ShopKind.FOOD:
			g.player.money -= s.price
			g.player.hp = Player.MAX_HP
			g.player.stamina = Player.MAX_STAMINA
			g.notify("Đã ăn phở: đầy máu và thể lực (-900 000 $)", 2.5)


## Đang mở cửa hàng: [1] mua, [E] đóng; đi xa thì tự đóng
static func update_shop(g: Game, e: Edges) -> void:
	if g.shop_open < 0:
		return
	var list := shops(g)
	var s: Shop = list[g.shop_open]
	var p := g.player.pos
	var far := Vector2(s.pos.x - p.x, s.pos.z - p.z).length() > 6.0
	if e.enter or far:
		g.shop_open = -1
		return
	if e.equip:
		buy(g, s)

# === End of file ===
