extends Control
## İlk Açılış KVKK (6698) & Google Play Gizlilik Onay Penceresi.
## Oyuncuyu toplanan oyun içi veriler hakkında şeffaf biçimde bilgilendirir;
## açık rıza (Onayla) veya yalnızca zorunlu yerel kayıt seçeneği sunar.

signal decided(granted: bool)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 65
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.80) if not ThemeManager.is_light_theme() else Color(0.16, 0.11, 0.07, 0.65)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var dialog := ThemeManager.make_card_panel(true, 26, 26)
	dialog.custom_minimum_size = Vector2(656, 0)
	center.add_child(dialog)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	dialog.add_child(vb)

	vb.add_child(ThemeManager.make_title("KVKK & GİZLİLİK ONAYI", 32, "gold_light", true))

	# Kaydırılabilir KVKK Aydınlatma Metni kutusu
	var text_box := PanelContainer.new()
	text_box.add_theme_stylebox_override("panel", ThemeManager.make_card_style(ThemeManager.get_color("card_dark"), ThemeManager.get_color("border_stone"), 16, 16, 14))
	text_box.custom_minimum_size = Vector2(0, 440)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var kvkk_text: String = (
		"6698 sayılı Kişisel Verilerin Korunması Kanunu (KVKK) ve Google Play Gizlilik Politikası kapsamında bilgilendirme:\n\n"
		+ "• Toplanan Oyun İçi Veriler: Oyun skorlarınız, en yüksek rekorlarınız, kombo ve temizlenen satır sayıları, oyun süresi, seçilen mod/tema/dil, kullanılan jokerler, Battle Pass ilerlemesi ve anonim rastgele oyuncu kimliği (UUID).\n\n"
		+ "• Toplanmayan Veriler: Gerçek adınız, T.C. kimlik numaranız, telefon numaranız, rehberiniz veya kesin konumunuz KESİNLİKLE toplanmaz.\n\n"
		+ "• Amaç ve Aktarım: Bu veriler oyun dengesini, kombo deneyimini ve performansı iyileştirmek; ayrıca mağaza sürümlerinde Google AdMob / Google Play Faturalandırma / Firebase Analytics hizmetlerini çalıştırmak amacıyla işlenir.\n\n"
		+ "• Haklarınız (KVKK m.11): Onayınızı istediğiniz zaman Ayarlar > KVKK & Gizlilik ekranından değiştirebilir veya yerel verilerinizi tamamen silebilirsiniz.\n\n"
		+ "Oyuna devam etmek için aşağıdan tercihinizi seçiniz:"
	)
	var body := ThemeManager.make_label(kvkk_text, 17, "text_main", false)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(body)
	text_box.add_child(scroll)
	vb.add_child(text_box)

	var accept_btn := ThemeManager.make_button("ONAYLA VE DEVAM ET", 24, "emerald", 18, "check")
	accept_btn.custom_minimum_size = Vector2(0, 82)
	accept_btn.pressed.connect(func() -> void:
		AudioManager.play_pickup()
		AnalyticsManager.set_consent(true)
		decided.emit(true)
		queue_free()
	)
	vb.add_child(accept_btn)

	var essential_btn := ThemeManager.make_button("SADECE ZORUNLU VERİLER", 19, "stone", 16)
	essential_btn.custom_minimum_size = Vector2(0, 62)
	essential_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		AnalyticsManager.set_consent(false)
		decided.emit(false)
		queue_free()
	)
	vb.add_child(essential_btn)
