require "json"
require "minitest/autorun"
require "json_schemer"

ROOT = File.expand_path("..", __dir__)
SCHEMA_PATH = File.join(ROOT, "schema", "custard.schema.json")

def base_custard(interface = nil)
  {
    "identifier" => "test", "language" => "ja_JP", "input_style" => "direct",
    "metadata" => { "custard_version" => "1.0", "display_name" => "Test" },
    "interface" => interface || {
      "key_style" => "pc_style",
      "key_layout" => { "type" => "grid_fit", "row_count" => 1, "column_count" => 1 },
      "keys" => []
    }
  }
end

def custom_key(key = nil)
  key ||= { "design" => { "label" => { "text" => "x" }, "color" => "normal" }, "press_actions" => [{ "type" => "input", "text" => "x" }], "longpress_actions" => { "start" => [], "repeat" => [] } }
  key["variations"] ||= []
  { "specifier_type" => "grid_fit", "specifier" => { "x" => -1.5, "y" => 0, "width" => -2, "height" => 1 }, "key_type" => "custom", "key" => key }
end

class CustardSchemaTests < Minitest::Test
  def setup
    flunk "#{SCHEMA_PATH} is missing" unless File.exist?(SCHEMA_PATH)
    @schema ||= JSON.parse(File.read(SCHEMA_PATH))
    @validator ||= JSONSchemer.schema(@schema, meta_schema: "https://json-schema.org/draft/2020-12/schema")
  end

  def accepts(value) = @validator.valid?(value)

  def test_meta_schema_and_existing_files
    assert JSONSchemer.schema(@schema, meta_schema: "https://json-schema.org/draft/2020-12/schema").valid_schema?
    layout_paths = Dir.glob("layouts/*.json", base: ROOT)
    refute_empty layout_paths, "No JSON layouts found in layouts/"
    layout_paths.each do |path|
      layout = JSON.parse(File.read(File.join(ROOT, path)))
      assert accepts(layout), path
    end
  end

  def test_actions
    actions = [
      { "type" => "input", "text" => "x" }, { "type" => "direct_input", "text" => "x" }, { "type" => "paste" }, { "type" => "__paste" },
      { "type" => "replace_default" }, { "type" => "replace_default", "replace_type" => nil, "fallbacks" => nil },
      { "type" => "replace_last_characters", "table" => { "a" => "b" } }, { "type" => "delete", "count" => -1 }, { "type" => "smart_delete_default" },
      { "type" => "smart_delete", "direction" => "forward", "targets" => ["."] }, { "type" => "select_candidate", "selection" => { "type" => "first" } },
      { "type" => "select_candidate", "selection" => { "type" => "offset", "value" => -2 } }, { "type" => "complete_character_form", "forms" => %w[halfwidth_katakana uppercase] },
      { "type" => "complete" }, { "type" => "move_cursor", "count" => -2 }, { "type" => "smart_move_cursor", "direction" => "backward", "targets" => [" "] },
      { "type" => "move_tab", "tab_type" => "custom", "identifier" => "foo" }, { "type" => "move_tab", "tab_type" => "system", "identifier" => "__qwerty_english" },
      { "type" => "enable_resizing_mode" }, { "type" => "toggle_cursor_bar" }, { "type" => "toggle_caps_lock_state" }, { "type" => "toggle_tab_bar" },
      { "type" => "dismiss_keyboard" }, { "type" => "launch_application", "scheme_type" => "shortcuts", "target" => "x" }
    ]
    actions.each do |action|
      doc = base_custard
      doc["interface"]["keys"] = [custom_key({ "design" => { "label" => { "text" => "x" }, "color" => "normal" }, "press_actions" => [action], "longpress_actions" => { "duration" => nil, "start" => [], "repeat" => [] } })]
      assert accepts(doc), action.inspect
    end
  end

  def test_label_variation_and_key_branches
    labels = [
      { "text" => "x" }, { "system_image" => "globe" }, { "type" => "text", "text" => "x" }, { "type" => "system_image", "system_image" => "globe" },
      { "type" => "main_and_sub", "main" => "a", "sub" => "b" }, { "type" => "main_and_directions", "main" => "a", "directions" => { "left" => "l", "top" => nil } }
    ]
    labels.each do |label|
      key = custom_key
      key["key"]["design"]["label"] = label
      key["key"]["variations"] = [
        { "type" => "flick_variation", "direction" => "left", "key" => { "design" => { "label" => { "text" => "v" } }, "press_actions" => [], "longpress_actions" => { "start" => [], "repeat" => [] } } },
        { "type" => "longpress_variation", "key" => { "design" => { "label" => { "type" => "main_and_sub", "main" => "v", "sub" => "s" } }, "press_actions" => [], "longpress_actions" => { "start" => [], "repeat" => [] } } }
      ]
      doc = base_custard; doc["interface"]["keys"] = [key]
      assert accepts(doc), label.inspect
    end
  end

  def test_layouts_and_system_keys
    layouts = [{ "type" => "grid_fit", "row_count" => -1.25, "column_count" => 3.5 }, { "type" => "grid_scroll", "direction" => "horizontal", "row_count" => -1.5, "column_count" => 2 }]
    specs = [["grid_fit", { "x" => -1, "y" => 0.5, "width" => -2.5, "height" => 1 }], ["grid_scroll", { "index" => 0 }]]
    types = %w[change_keyboard qwerty_language_switch qwerty_shift qwerty_dynamic_change qwerty_space enter upper_lower next_candidate flick_kogaki flick_kutoten flick_hira_tab flick_abc_tab flick_star123_tab]
    layouts.each do |layout|
      specs.each do |spec_type, spec|
        types.each do |system_type|
          doc = base_custard("key_style" => "pc_style", "key_layout" => layout, "keys" => [{ "specifier_type" => spec_type, "specifier" => spec, "key_type" => "system", "key" => { "type" => system_type } }])
          ok = !%w[qwerty_language_switch qwerty_shift qwerty_dynamic_change qwerty_space].include?(system_type) || layout["type"] == "grid_fit"
          assert_equal ok, accepts(doc), [layout, spec_type, system_type].inspect
        end
      end
    end
  end

  def test_rejects_missing_wrong_enum_and_unknown
    cases = []
    d = base_custard; d["metadata"].delete("display_name"); cases << d
    d = base_custard; d["language"] = "xx"; cases << d
    bad_keys = [
      { "design" => { "label" => { "type" => "text", "text" => "x", "extra" => 1 }, "color" => "normal" }, "press_actions" => [], "longpress_actions" => { "start" => [], "repeat" => [] } },
      { "design" => { "label" => { "type" => "main_and_sub", "main" => "x" }, "color" => "normal" }, "press_actions" => [], "longpress_actions" => { "start" => [], "repeat" => [] } },
      { "design" => { "label" => { "text" => "x" }, "color" => "bad" }, "press_actions" => [], "longpress_actions" => { "start" => [], "repeat" => [] } },
      { "design" => { "label" => { "text" => "x" }, "color" => "normal" }, "press_actions" => [{ "type" => "delete" }], "longpress_actions" => { "start" => [], "repeat" => [] } },
      { "design" => { "label" => { "type" => "text", "text" => "x" }, "color" => "normal" }, "press_actions" => [{ "type" => "select_candidate", "selection" => "first" }], "longpress_actions" => { "start" => [], "repeat" => [] } }
    ]
    bad_keys.each_with_index do |key, index|
      d = base_custard; d["interface"]["key_style"] = "tenkey_style" if index == 3; d["interface"]["keys"] = [custom_key(key)]; cases << d
    end
    cases.each { |doc| refute accepts(doc), doc.inspect }
  end

  def test_optional_values_unknown_actions_and_qwerty_constraints
    [nil, "normal", "light"].each do |duration|
      doc = base_custard; doc["interface"]["keys"] = [custom_key]; doc["interface"]["keys"][0]["key"]["longpress_actions"]["duration"] = duration
      assert accepts(doc), duration.inspect
    end
    doc = base_custard; doc["interface"]["keys"] = [custom_key]; doc["interface"]["keys"][0]["key"]["shows_tap_bubble"] = nil
    assert accepts(doc)
    doc["interface"]["keys"][0]["key"]["shows_tap_bubble"] = "yes"; refute accepts(doc)
    doc = base_custard; doc["interface"]["keys"] = [custom_key]; doc["interface"]["keys"][0]["key"]["press_actions"] = [{ "type" => "unknown" }]
    refute accepts(doc)
    [["tenkey_style", "grid_fit"], ["pc_style", "grid_scroll"]].each do |style, kind|
      layout = kind == "grid_fit" ? { "type" => kind, "row_count" => 1, "column_count" => 1 } : { "type" => kind, "direction" => "vertical", "row_count" => 1, "column_count" => 1 }
      interface = { "key_style" => style, "key_layout" => layout, "keys" => [{ "specifier_type" => "grid_fit", "specifier" => { "x" => 0, "y" => 0, "width" => 1, "height" => 1 }, "key_type" => "system", "key" => { "type" => "qwerty_space" } }] }
      refute accepts(base_custard(interface))
    end
  end

  def test_action_required_fields_and_types
    actions = [
      { "type" => "input" }, { "type" => "direct_input", "text" => 1 }, { "type" => "replace_last_characters" }, { "type" => "replace_last_characters", "table" => { "a" => 2 } },
      { "type" => "delete" }, { "type" => "move_cursor", "count" => 1.2 }, { "type" => "smart_delete", "direction" => "sideways", "targets" => [] },
      { "type" => "select_candidate", "selection" => { "type" => "exact" } }, { "type" => "complete_character_form", "forms" => ["bad"] },
      { "type" => "move_tab", "tab_type" => "system", "identifier" => "unknown" }, { "type" => "launch_application", "scheme_type" => "bad", "target" => "x" }
    ]
    actions.each do |action|
      doc = base_custard; key = custom_key; key["key"]["press_actions"] = [action]; doc["interface"]["keys"] = [key]
      refute accepts(doc), action.inspect
    end
  end

  def test_flick_and_grid_scroll_required_values
    key = custom_key; key["specifier_type"] = "grid_scroll"; key["specifier"] = { "index" => 0 }
    interface = { "key_style" => "pc_style", "key_layout" => { "type" => "grid_scroll", "direction" => "vertical", "row_count" => 2, "column_count" => 3 }, "keys" => [key] }
    assert accepts(base_custard(interface))
    ["diagonal", nil].each do |direction|
      variation = { "type" => "flick_variation", "direction" => direction, "key" => { "design" => { "label" => { "text" => "v" } }, "press_actions" => [], "longpress_actions" => { "start" => [], "repeat" => [] } } }
      variation.delete("direction") if direction.nil?
      fixture = base_custard; fixture["interface"]["keys"] = [custom_key]; fixture["interface"]["keys"][0]["key"]["variations"] = [variation]
      refute accepts(fixture), direction.inspect
    end
    [
      { "type" => "grid_scroll", "row_count" => 2, "column_count" => 3 },
      { "type" => "grid_scroll", "direction" => "diagonal", "row_count" => 2, "column_count" => 3 }
    ].each do |layout|
      fixture = base_custard; fixture["interface"]["key_layout"] = layout; fixture["interface"]["keys"] = [key]
      refute accepts(fixture), layout.inspect
    end
    fixture = base_custard; key["specifier"]["index"] = 0.5; fixture["interface"]["keys"] = [key]
    refute accepts(fixture)
  end

  def test_legacy_label_ambiguity_is_rejected
    doc = base_custard; key = custom_key; key["key"]["design"]["label"] = { "text" => "x", "system_image" => "globe" }; doc["interface"]["keys"] = [key]
    refute accepts(doc)
  end
end
