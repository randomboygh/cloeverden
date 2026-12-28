extends RefCounted
## The client's static caches that outlive a scene and must be dropped together (UI-15): one place
## to add a new cache to, so a restart with other bundles, a server's mods or a hot reload cannot
## forget one. Nothing here is state: each call only asks the owner to forget.

const TableLock := preload("res://src/shared/content/table_lock.gd")
const Lang := preload("res://src/shared/content/lang.gd")
const PixelTextures := preload("res://src/client/common/pixel_textures.gd")
const MeshFaces := preload("res://src/client/world/mesh_faces.gd")
const VoxelProps := preload("res://src/client/view/models/voxel_props.gd")
const ModelCells := preload("res://src/client/view/models/model_cells.gd")
const Figure := preload("res://src/client/view/figures/figure.gd")
const ItemIcons := preload("res://src/client/common/item_icons.gd")
const KnowledgeBook := preload("res://src/client/ui/book/knowledge_book.gd")
const BookMarks := preload("res://src/client/ui/book/book_marks.gd")
const NewsMarks := preload("res://src/client/ui/kit/news_marks.gd")
const KnownBiomes := preload("res://src/client/game/known_biomes.gd")
const Updates := preload("res://src/client/net/updates.gd")


## A scene starts: what the last one worked out of its materials goes, as another world's bundles may number them otherwise.
static func forget_materials() -> void:
	TableLock.begin_change()
	PixelTextures.begin_scene()
	MeshFaces.forget()
	ModelCells.prepare()
	TableLock.end_change()


## What the player has seen (the dots of the interface, the biomes they were in), read of this device's files: a scene may
## start after those were wiped (Settings.wipe_all) or brought from another device (SavesFile).
static func forget_marks() -> void:
	Updates.forget()
	NewsMarks.forget()
	BookMarks.forget()
	KnownBiomes.forget()


## What was read of the mods' files (the server's instead of the game's own, or back; a reload):
## read anew.
static func forget_files() -> void:
	Lang.reread()
	VoxelProps.forget()
	TableLock.begin_change()
	ModelCells.prepare()
	TableLock.end_change()
	ItemIcons.forget()
	KnowledgeBook.forget()
	Figure.forget()
