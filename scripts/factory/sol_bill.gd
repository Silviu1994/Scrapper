class_name SolBill
extends Resource

# What the player owes Sol, and how much of every sale goes to paying it. The debt is the sum of the lines.
@export var seller := ""
## Who it is made out to when the player signs with no name.
@export var customer := ""
## [what, price in credits] for each thing on the bill.
@export var lines: Array = []
@export_range(1, 100) var share_percent := 25

func total() -> int:
	var sum := 0
	for row: Array in lines:
		sum += row[1]
	return sum

# Sol's cut of an amount, in whole credits, rounded up.
@warning_ignore("integer_division")
func cut(amount: int) -> int:
	return (amount * share_percent + 99) / 100

# An amount of the debt as it is written, in thousands: 50,000.
static func figure(amount: int) -> String:
	var text := str(amount)
	for i in range(text.length() - 3, 0, -3):
		text = text.insert(i, ",")
	return text
