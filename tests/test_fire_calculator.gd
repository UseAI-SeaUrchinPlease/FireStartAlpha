extends SceneTree

var _failures := 0


func _init() -> void:
	var fuel := _item(ItemData.FireRole.FUEL, 30.0)
	var tinder := _item(ItemData.FireRole.TINDER, 10.0)
	var igniter := _item(ItemData.FireRole.IGNITER, 20.0)

	var empty: Dictionary[ItemData, int] = {}
	_check(FireCalculator.temperature(empty) == 0.0, "nothing gives no heat")

	var no_igniter: Dictionary[ItemData, int] = {fuel: 3, tinder: 2}
	_check(FireCalculator.temperature(no_igniter) == 0.0, "no igniter gives no heat")

	var no_tinder: Dictionary[ItemData, int] = {fuel: 3, igniter: 1}
	_check(FireCalculator.temperature(no_tinder) == 0.0, "no tinder gives no heat")

	var zero_tinder: Dictionary[ItemData, int] = {fuel: 3, tinder: 0, igniter: 1}
	_check(FireCalculator.temperature(zero_tinder) == 0.0, "a tinder count of zero does not count")

	var full: Dictionary[ItemData, int] = {fuel: 3, tinder: 2, igniter: 1}
	_check(FireCalculator.temperature(full) == 130.0, "heat is the sum of item heat times count")

	var ash_tinder := _item(ItemData.FireRole.IGNITER, 5.0)
	ash_tinder.tinder_heat_multiplier = 2.0
	var with_ash: Dictionary[ItemData, int] = {fuel: 3, tinder: 2, ash_tinder: 1}
	_check(FireCalculator.temperature(with_ash) == 135.0, "ash tinder doubles the twigs' heat")
	var two_ash: Dictionary[ItemData, int] = {fuel: 3, tinder: 2, ash_tinder: 2}
	_check(FireCalculator.temperature(two_ash) == 140.0, "a second ash tinder does not double again")
	var ash_only: Dictionary[ItemData, int] = {fuel: 3, ash_tinder: 1}
	_check(FireCalculator.temperature(ash_only) == 0.0, "ash tinder is not a twig, so a fire still needs one")

	fuel.cooling_slowdown = 0.05
	var amber := _item(ItemData.FireRole.FUEL, 30.0)
	amber.barrier_bonus = 16.0
	var night_fire: Dictionary[ItemData, int] = {fuel: 4, amber: 2, tinder: 1, igniter: 1}
	_check(is_equal_approx(FireCalculator.cooling_slowdown(night_fire), 0.2), "each wood adds to the cooling slowdown")
	_check(is_equal_approx(FireCalculator.barrier_bonus(night_fire), 32.0), "each amber wood adds to the barrier")

	var dry: Dictionary[ItemData, int] = {fuel: 3, tinder: 2, igniter: 1}
	_check(is_equal_approx(FireCalculator.temperature(dry, true), 130.0 * 0.7), "rain lowers the fire to 0.7")
	var scale := _item(ItemData.FireRole.IGNITER, 40.0)
	scale.shields_from_rain = true
	var shielded: Dictionary[ItemData, int] = {fuel: 3, tinder: 2, scale: 1}
	_check(is_equal_approx(FireCalculator.temperature(shielded, true), 150.0 * 0.9), "a salamander scale softens rain to 0.9")
	_check(FireCalculator.temperature(shielded) == 150.0, "a scale changes nothing on a dry day")

	if _failures == 0:
		print("test_fire_calculator: OK")
	quit(1 if _failures > 0 else 0)


func _item(role: ItemData.FireRole, heat: float) -> ItemData:
	var item := ItemData.new()
	item.fire_role = role
	item.heat = heat
	return item


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
