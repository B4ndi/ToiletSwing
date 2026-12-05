extends SceneTree
const Wallet := preload("res://ChestWallet.gd")

func _initialize() -> void:
	var cfg := ConfigFile.new()
	var pass_all := Wallet.from_career(cfg,750,[]) == 750
	pass_all = pass_all and Wallet.from_career(cfg,750,["older-apple-pack"]) == 0
	cfg.set_value("player","earned_coins",400)
	pass_all = pass_all and Wallet.from_career(cfg,890,["older-apple-pack"]) == 400
	cfg.set_value("player","earned_coins",5000)
	pass_all = pass_all and Wallet.from_career(cfg,25,[]) == 25
	cfg.set_value("player","earned_coins","unverified")
	pass_all = pass_all and Wallet.from_career(cfg,800,[]) == 0
	pass_all = pass_all and Wallet.after_standard_spend(300,620) == 300
	pass_all = pass_all and Wallet.after_standard_spend(300,215) == 215
	pass_all = pass_all and Wallet.can_open(300,500,150) and not Wallet.can_open(20,500,150)
	pass_all = pass_all and not Wallet.can_open(800,500,150)
	print("Earned-only chest wallet: ",pass_all)
	quit(0 if pass_all else 1)
