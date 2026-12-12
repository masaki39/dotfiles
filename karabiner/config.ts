import {
  rule,
  map,
  writeToProfile,
  toKey,
  toHyper,
  ifDevice,
} from 'karabiner.ts'

const builtIn = ifDevice({ is_built_in_keyboard: true })
const external = builtIn.unless()
// Holding longer than this cancels the tap-alone action
const tapTimeout = { 'basic.to_if_alone_timeout_milliseconds': 200 }

writeToProfile('Default profile', [

  rule('Tab Navigation').manipulators([
    map('h', ['command', 'option']).to('left_arrow', ['command', 'option']),
    map('l', ['command', 'option']).to('right_arrow', ['command', 'option']),
  ]),

  rule('Semicolon Hyper').manipulators([
    map('semicolon', undefined, 'any')
      .to(toHyper())
      .toIfAlone('semicolon')
      .parameters({ 'basic.to_if_alone_timeout_milliseconds': 200 }),
  ]),

  // Built-in keyboard: modifiers when held, IME/Escape when tapped alone
  rule('Built-in: Caps Lock to Control, Escape + Eisuu alone', builtIn).manipulators([
    map('caps_lock', undefined, 'any')
      .to('left_control')
      .toIfAlone([toKey('escape'), toKey('japanese_eisuu')])
      .parameters(tapTimeout),
  ]),

  rule('Built-in: Left CMD alone to Eisuu, Right CMD alone to Kana', builtIn).manipulators([
    map('left_command', undefined, 'any').to('left_command').toIfAlone('japanese_eisuu').parameters(tapTimeout),
    map('right_command', undefined, 'any').to('right_command').toIfAlone('japanese_kana').parameters(tapTimeout),
  ]),

  rule('Caps Lock to Control').manipulators([
    map('caps_lock', undefined, 'any').to('left_control'),
  ]),

  rule('Escape to Eisuu').manipulators([
    map('escape').to([toKey('escape'), toKey('japanese_eisuu')]),
  ]),

  rule('External: Right CMD to Eisuu, Right OPT to Kana', external).manipulators([
    map('right_command').to('japanese_eisuu'),
    map('right_option').to('japanese_kana'),
  ]),

])
