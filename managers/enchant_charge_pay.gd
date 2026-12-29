class_name EnchantChargePay
extends Node
var board: Board
var payment: Payment:
	get:
		return board.get_node("Payment")

func init_enchant_charge(new_board: Board):
	board = new_board

func pay_charge(card: Card):
	var enchant: Enchant = card.ability
	var root: Card = card.root
	# CPUはダスト優先で自動配分する
	if board.trial_mode or board.is_cpu(card.controller):
		var charge := enchant.charge(card, board)
		var shadow := mini(board.shadow.sakura, charge)
		var aura := mini(
			card.controller.aura.sakura, charge - shadow
		)
		root.controller.move_sakura(
			Faction.FSZ.Shadow, Faction.FSZ.Shadow, shadow,
			null, root
		)
		root.controller.move_sakura(
			Faction.FSZ.AllyAura, Faction.FSZ.AllyAura, aura,
			null, root
		)
		return
	payment.setup(
		board.shadow.sakura,
		card.controller.aura.sakura,
		0,
		enchant.charge(card, board)
	)
	board.view_source = payment
	board.exit_view_mode()
	var result: Array = await payment.confirm_payment
	var shadow: int = result[0]
	var aura: int = result[1]
	var _seed: int = result[2]
	board.free_view_mode()
	root.controller.move_sakura(
		Faction.FSZ.Shadow, Faction.FSZ.Shadow, shadow,
		null, root
	)
	root.controller.move_sakura(
		Faction.FSZ.AllyAura, Faction.FSZ.AllyAura, aura,
		null, root
	)
