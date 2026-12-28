from pathlib import Path

output_dir = Path.home() / "cards" / "hoge"
output_dir.mkdir(parents=True, exist_ok=True)

png_files = """
00_hajimari_a_l_a_1.png
00_hajimari_a_l_a_2.png
00_hajimari_a_n_1.png
00_hajimari_a_n_2.png
00_hajimari_a_n_3.png
00_hajimari_a_n_4.png
00_hajimari_a_n_5.png
00_hajimari_a_n_6.png
00_hajimari_a_n_7.png
00_hajimari_a_n_8.png
00_hajimari_a_n_9.png
00_hajimari_a_s_1.png
00_hajimari_a_s_2.png
00_hajimari_a_s_3.png
00_hajimari_a_s_4.png
00_hajimari_b_l_a_1.png
00_hajimari_b_l_a_2.png
00_hajimari_b_n_1.png
00_hajimari_b_n_2.png
00_hajimari_b_n_3.png
00_hajimari_b_n_4.png
00_hajimari_b_n_5.png
00_hajimari_b_n_6.png
00_hajimari_b_n_7.png
00_hajimari_b_n_8.png
00_hajimari_b_n_9.png
00_hajimari_b_s_1.png
00_hajimari_b_s_2.png
00_hajimari_b_s_3.png
00_hajimari_b_s_4.png
"""

template = """extends Ability

func name(card: Card, board: Board) -> String:
	return ""

func effect(card: Card, board: Board) -> void:
	pass
"""

for filename in png_files.split():
    stem = Path(filename).stem
    output_file = output_dir / f"a_{stem}.gd"

    if output_file.exists():
        print(f"Skip: {output_file.name}")
        continue

    output_file.write_text(template, encoding="utf-8")
    print(f"Created: {output_file.name}")

print(f"\\n完了: {output_dir}")