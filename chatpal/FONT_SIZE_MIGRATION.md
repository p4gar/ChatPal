# Font Size Management Guide

This project now uses a centralized `AppTheme` provider (via the `provider` package) to manage font sizes globally across all pages.

## How It Works

1. **AppTheme Provider** (`lib/app_theme.dart`):
   - Manages the base font size (default: 16.0)
   - Provides pre-scaled sizes: heading, title, body, small, extra small
   - Pre-built TextStyle objects for common text types
   - Notifies all listeners when font size changes

2. **Wrapped App** (`lib/main.dart`):
   - The entire app is wrapped with `ChangeNotifierProvider<AppTheme>`
   - Any page can access and listen to font size changes

3. **Settings Page** (`lib/settings_page.dart`):
   - Loads font size from Firestore on init
   - Updates the AppTheme provider when user saves settings
   - All pages automatically rebuild with new font sizes

## Using AppTheme in Your Pages

### Option 1: Simple Watch (Recommended for most widgets)

Use `context.watch<AppTheme>()` to access the provider and trigger rebuilds:

```dart
import 'package:provider/provider.dart';
import 'app_theme.dart';

// In your build method:
@override
Widget build(BuildContext context) {
  final appTheme = context.watch<AppTheme>(); // Rebuilds when font size changes
  
  return Text(
    'Hello',
    style: appTheme.bodyStyle, // Automatically scales with user preference
  );
}
```

### Option 2: Direct Access (when you just need the value)

Use `context.read<AppTheme>()` if you only need the value once:

```dart
final fontSize = context.read<AppTheme>().bodyFontSize;
```

## Pre-Built Text Styles

The `AppTheme` class provides these ready-to-use TextStyle objects:

```dart
final appTheme = context.watch<AppTheme>();

// Pre-built styles (recommended)
Text('Heading', style: appTheme.headingStyle);      // +12 from base, bold
Text('Title', style: appTheme.titleStyle);          // +2 from base, bold
Text('Body', style: appTheme.bodyStyle);            // base size
Text('Small', style: appTheme.smallStyle);          // -2 from base
Text('Extra Small', style: appTheme.extraSmallStyle); // -4 from base
```

Or access raw font sizes:

```dart
final appTheme = context.watch<AppTheme>();
appTheme.headingFontSize   // base + 12
appTheme.titleFontSize     // base + 2
appTheme.bodyFontSize      // base size
appTheme.smallFontSize     // base - 2
appTheme.extraSmallFontSize // base - 4
```

## Migration Example

### Before (Hardcoded):
```dart
Text(
  'Welcome',
  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
)
```

### After (Dynamic):
```dart
import 'package:provider/provider.dart';
import 'app_theme.dart';

// In your widget
final appTheme = context.watch<AppTheme>();
Text(
  'Welcome',
  style: appTheme.titleStyle,
)
```

## How Font Size Changes Propagate

1. User opens Settings page
2. Settings page loads user's saved font size from Firestore
3. `settings_page.dart` calls `context.read<AppTheme>().setFontSize(newSize)`
4. `AppTheme` notifies all listeners via `notifyListeners()`
5. All widgets using `context.watch<AppTheme>()` automatically rebuild
6. New font sizes appear immediately across all open pages

## Best Practices

1. **Use pre-built styles**: `appTheme.bodyStyle`, `appTheme.titleStyle`, etc.
   - Consistent scaling
   - Easier to maintain

2. **Watch at the lowest level**: Only wrap widgets that need the text in `context.watch<AppTheme>()`
   - Reduces unnecessary rebuilds
   - Better performance

3. **Use titleStyle for section headers**: Replaces most `TextStyle(fontSize: 18, fontWeight: FontWeight.bold)`

4. **Use bodyStyle for main content**: Replaces most `TextStyle(fontSize: 16)`

## Quick Migration Checklist

For each page (`home_page.dart`, `learning_page.dart`, `scam_check_page.dart`, etc.):

- [ ] Add imports: `import 'package:provider/provider.dart'; import 'app_theme.dart';`
- [ ] Replace hardcoded heading/title styles with `appTheme.titleStyle`
- [ ] Replace hardcoded body text with `appTheme.bodyStyle`
- [ ] Replace hardcoded small text with `appTheme.smallStyle`
- [ ] Test by changing font size in Settings and verifying text updates on all pages

