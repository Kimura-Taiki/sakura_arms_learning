#class_name ReshuffleDamage
extends Damage

func from_fsz() -> Faction.FSZ:
	return Faction.FSZ.AllyLife

func to_fsz() -> Faction.FSZ:
	return Faction.FSZ.AllyFlare
