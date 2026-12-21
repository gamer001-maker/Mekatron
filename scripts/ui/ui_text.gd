# Arayüzdeki ortak yazı biçimleri: kürek hızı ve seviye.
class_name UiText
extends RefCounted


## Darbe süresini başlangıç küreğine göre hız çarpanı olarak yazar: ×1,18
static func speed(dig_time: float) -> String:
	var text: String = "×%.2f" % (GameState.BALANCE.dig_time / dig_time)
	return text.replace(".", ",") if TranslationServer.get_locale().begins_with("tr") else text


static func level(value: int) -> String:
	return TranslationServer.translate("UI_LEVEL").format({"level": value})
