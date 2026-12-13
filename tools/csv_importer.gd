
tool
extends EditorScript

const CSV_PATH = "res://csv/weapontemplates.csv"
const OUTPUT_DIR = "res://resources/Weapons/"
const TEXTURE_DIR = "res://textures/weapons/png/"

const STR_FIELDS = [
	"display", 
	"desc",
]

# Properties that should be integers
const INT_FIELDS = [
	"type",
	"dmgType",
	"projNumber",
	"deviation",
	"burst",
	"minDmg", 
	"maxDmg",
	"aoe",
	"speed",
	"beamLength",
	"beamWidth",
	"turn_rate_deg"
]

# Properties that should be booleans
const BOOL_FIELDS = [
	"forPlayer",
	"isPiercing"
]

var max_rows:int = 100
var do_row:int = 0

func _run():

	var file = File.new()

	if not file.file_exists(CSV_PATH):
		print("ERROR: CSV file not found: ", CSV_PATH)
		return

	var error = file.open(CSV_PATH, File.READ)

	if error != OK:
		print("ERROR: Could not open CSV.")
		return

	# Read CSV headers
	var headers = file.get_csv_line(",")

	if headers.empty():
		print("ERROR: CSV has no headers.")
		file.close()
		return

	var updated:int = 0
	var generated:int = 0
	var row_number = 1

	var dir = Directory.new()
	dir.make_dir_recursive(OUTPUT_DIR)

	# Read each weapon row
	while not file.eof_reached():

		var row = file.get_csv_line(",")

		if row_number == max_rows:
			file.close()
			break

			print("--------------------------------")
			print("max rows reached")
			
		row_number += 1
		
		
		if do_row != 0 and row_number != do_row:
			continue
					

		# Skip empty rows
		if row.size() == 0:
			continue

		var has_data = false

		for value in row:
			if value.strip_edges() != "":
				has_data = true
				break

		if not has_data:
			continue

		if row.size() != headers.size():
			print("WARNING: Invalid column count on row ", row_number)
			continue

		var weapon = Weapon_Res.new()

		# Assign CSV values to weapon properties
		for i in range(headers.size()):

			var property = headers[i].strip_edges()
			var value = row[i].strip_edges()
			
#			print(property, ": ", value)

			if not weapon.has_method("get") or not (property in weapon):
				print("WARNING: Unknown property: ", property)
				continue

			if property in STR_FIELDS:
					
				weapon.set(property, value)
				
			elif property in INT_FIELDS:
				weapon.set(property, int(value))

			elif property in BOOL_FIELDS:
				weapon.set(
					property,
					value.to_lower() in ["1", "true", "yes"]
				)

			elif property == "texture":
				if value != "":
					var texture_path = TEXTURE_DIR + value + ".png"
					var texture = load(texture_path)
					if texture is Texture:
						weapon.texture = texture
					else:
						print("WARNING: Missing texture: ", texture_path)

			else:
				weapon.set(property, float(value))

		# Create a safe filename
		var filename = weapon.display.to_lower()
		filename = filename.replace(" ", "_")
		filename = filename.replace("/", "_")
		filename = filename.replace("\\", "_")

		var save_path = OUTPUT_DIR + filename + ".tres"
		print("path: ", save_path)
		var existing = File.new()
		var file_exists = existing.file_exists(save_path)
		print("exists: ", file_exists)

		# Save resource
		var save_error = ResourceSaver.save(
			save_path,
			weapon
		)

		if save_error == OK:
			if file_exists:
				updated += 1
				print("UPDATED: ", save_path)
			else:
				generated += 1
				print("CREATED: ", save_path)
		else:
			print("ERROR saving: ", save_path, " Error: ", save_error)


	file.close()

	print("--------------------------------")
	print("WEAPON IMPORT COMPLETE")
	print("Updated: ", updated)
	print("Generated: ", generated)
	print("--------------------------------")
