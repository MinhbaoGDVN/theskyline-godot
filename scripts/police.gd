# Ported from: src/police.rs (phần enum Arrest; struct Cop nằm trong cop.gd)
# Trạng thái bắt giữ của người chơi
class_name Police
extends RefCounted

enum Arrest { FREE, CARRIED, JAILED }

# === End of file ===
