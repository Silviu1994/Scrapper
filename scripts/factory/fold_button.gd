class_name FoldButton
extends PushButton

# Moves a folding part of the truck: the Recycler's rollers or the ramp. Lit while the part
# is away from where it rests at the start.
var fold: Folding

func setup(owner_of: Folding, caption: String, word: String) -> void:
	fold = owner_of
	name = caption.to_pascal_case()
	build(caption, word, Color("71e0ff"), Color("23363e"))
