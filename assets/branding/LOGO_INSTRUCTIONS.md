# EvilFinance — Custom Logo Instructions

## How to use a custom PNG logo

1. Place your PNG file in this folder:
   ```
   assets/branding/logo.png
   ```

2. The app will automatically use `logo.png` wherever the logo appears:
   - Splash screen
   - Onboarding
   - Dashboard app bar
   - About screen

3. If `logo.png` is not present, the app falls back to the built-in drawn logo.

## Recommended specifications

| Property      | Value                     |
|---------------|---------------------------|
| Format        | PNG with transparency      |
| Dimensions    | 512 × 512 px minimum       |
| Aspect ratio  | 1:1 (square)              |
| Color mode    | RGBA (transparency OK)    |
| Max file size | < 500 KB                  |

## File name

The expected file name is exactly:
```
logo.png
```
(lowercase, no spaces)

## Dark/Light variants (optional)

You can also provide:
- `logo_dark.png`  — used on dark backgrounds
- `logo_light.png` — used on light backgrounds

If only `logo.png` is provided, it is used in all contexts.

## Integration

The `BrandLogo` widget handles PNG vs drawn-logo selection automatically.
You do NOT need to change any code — just drop the file here and hot-restart.
