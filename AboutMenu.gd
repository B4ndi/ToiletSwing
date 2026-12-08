extends RefCounted

const SwingTheme := preload("res://SwingTheme.gd")
const STOREKIT_NOTICE := """MIT License

Copyright (c) 2026 araid80

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE."""

const POLICY_URL := "https://toilet-swing-support.lavishbench5.chatgpt.site/privacy/"
const SUPPORT_URL := "https://toilet-swing-support.lavishbench5.chatgpt.site/support/"

static func build(menu) -> void:
	var panel: VBoxContainer = menu.card(menu.column, Color("#f4e4c6"), Color("#83ad9e"))
	var title: Label = menu.aligned_label(panel, "Privacy", 32, SwingTheme.INK, true)
	title.name = "PrivacyTitle"
	for line in [
			"Toilet Swing plays offline. It does not create an account, show ads, or track your play.",
			"Your course progress, best times, coins, and skins are saved on your device. Deleting the app removes its local save; device backups are managed by your operating system.",
			"The game no longer sells coin packs. It can still finish eligible legacy Apple transactions. Apple handles App Store and TestFlight data under its own privacy policy."]:
		var paragraph: Label = menu.aligned_label(panel, line, 18, SwingTheme.INK)
		paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_web_link(menu, panel, "Open privacy policy", "PrivacyPolicyLinkButton", POLICY_URL)
	add_web_link(menu, panel, "Get support", "SupportLinkButton", SUPPORT_URL)
	var licenses: Button = menu.action(panel, "Open-source licenses", menu.TEAL, func():
		var list: Control = panel.get_node_or_null("LicenseTexts")
		if is_instance_valid(list):
			list.visible = not list.visible
			if list.visible: menu.scroller.ensure_control_visible(list.get_child(0))
			return
		var block := VBoxContainer.new()
		block.name = "LicenseTexts"
		panel.add_child(block)
		menu.aligned_label(block, "Godot Engine", 21, SwingTheme.INK, true)
		menu.aligned_label(block, Engine.get_license_text(), 15, SwingTheme.INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu.aligned_label(block, "GodotStoreKit", 21, SwingTheme.INK, true)
		menu.aligned_label(block, STOREKIT_NOTICE, 15, SwingTheme.INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART)
	licenses.name = "LicensesButton"
	var back: Button = menu.action(menu.column, "Back to levels", menu.TEAL, menu.show_page.bind("Levels"))
	back.name = "PrivacyBackButton"

static func add_web_link(menu, panel: VBoxContainer, title: String, button_name: String, url: String) -> void:
	var link: Button = menu.action(panel, title, menu.GREEN, func():
		var fallback_name := button_name + "Fallback"
		if OS.shell_open(url) != OK and not panel.has_node(NodePath(fallback_name)):
			var fallback: Label = menu.aligned_label(panel, url, 15, SwingTheme.INK)
			fallback.name = fallback_name
			fallback.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			menu.scroller.ensure_control_visible(fallback))
	link.name = button_name
