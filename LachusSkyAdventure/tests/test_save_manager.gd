extends GutTest
## Tests for the encrypted, integrity-checked save system, including the
## anti-tamper path: a save whose contents are altered on disk must be rejected.

const TEST_SLOT := 2

func before_each() -> void:
	SaveManager.delete_save(TEST_SLOT)
	SaveManager._cache.clear()

func after_all() -> void:
	SaveManager.delete_save(TEST_SLOT)

func test_new_game_data_shape() -> void:
	var d := SaveManager.new_game_data()
	assert_has(d, "profile")
	assert_has(d, "economy")
	assert_has(d, "progress")
	assert_eq(d["profile"]["player_level"], 1)

func test_save_load_roundtrip() -> void:
	var d := SaveManager.new_game_data()
	d["economy"]["coins"] = 1234
	d["progress"]["highest_level"] = 7
	assert_true(SaveManager.save_game(TEST_SLOT, d))
	SaveManager._cache.clear()
	var loaded := SaveManager.load_game(TEST_SLOT)
	assert_eq(loaded["economy"]["coins"], 1234)
	assert_eq(loaded["progress"]["highest_level"], 7)

func test_tampered_save_is_rejected() -> void:
	var d := SaveManager.new_game_data()
	d["economy"]["coins"] = 10
	SaveManager.save_game(TEST_SLOT, d)
	SaveManager._cache.clear()

	# Corrupt the encrypted file's bytes to simulate an external editor.
	var path := SaveManager._slot_path(TEST_SLOT)
	var f := FileAccess.open(path, FileAccess.READ_WRITE)
	assert_not_null(f, "save file should exist")
	f.seek(f.get_length() / 2)
	f.store_8(f.get_8() ^ 0xFF)
	f.close()

	# Either decryption fails or the HMAC check fails — both yield an empty dict.
	var loaded := SaveManager.load_game(TEST_SLOT)
	assert_true(loaded.is_empty(), "tampered save must be rejected")

func test_missing_slot_returns_empty() -> void:
	SaveManager.delete_save(TEST_SLOT)
	SaveManager._cache.clear()
	assert_true(SaveManager.load_game(TEST_SLOT).is_empty())
