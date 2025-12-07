# Fix Thai Font Fallback

## The Root Cause

The issue within the **Fontconfig** system, which manages applications fonts.

Here is the exact sequence of events:

1. **Style Mismatch:** `Noto Sans` set as your default. It has many styles, but the corresponding `Noto Sans Thai` has fewer styles.

2. **Font Request:** When you select "Noto Sans Bold Italic," the system does two things:
   - ("The Quick Brown Fox..."): It used `Noto Sans Bold Italic` and displays it correctly.
   - ("สุนัขจิ้งจอก..."): It identifies that `Noto Sans` does not have Thai glyphs and looks for `Noto Sans Thai`.

3. **The Failed Search:** The system tries to find `Noto Sans Thai Bold Italic`. This font style **does not exist**.

4. **Incorrect Fallback:** Instead of intelligently finding the _closest_ available style (like `Noto Sans Thai Bold`). System's Fontconfig rules have another font, `TH SarabunNew`, listed as a high-priority fallback for the Thai language. Fontconfig gives up on the Noto family and jumps to the next font that _can_ display Thai, which is `TH SarabunNew`.

> **Summary:** System is configured to use `TH SarabunNew` as a "catch-all" fallback for any Thai font request that fails, which is overriding the correct behavior of sticking with the `Noto Sans Thai` family.

### How the Fix Works

Create a **custom Fontconfig rule** that has a higher priority than system rule.

This new rule will explicitly tell Fontconfig:

> "For any text identified as Thai (`th`) that requests a `sans-serif` font, you **must** `prepend` (put at the top of the list) `Noto Sans Thai` as the **first choice**, no matter what."

This forces the system to always try `Noto Sans Thai` first. When it fails to find `Noto Sans Thai Bold Italic`, it will stay within that family and use the next-closest style it _does_ have, such as `Noto Sans Thai Bold`.

### How to Fix (Step-by-Step)

You can fix this by creating one small configuration file.

1.**Open a Terminal**

2.**Create the User Configuration Directory**

This command ensures the directory for user-specific font rules exists.

```bash
mkdir -p ~/.config/fontconfig/conf.d/
```

3.**Create a New Configuration File**

Use a text editor like `nano` to create the file. The `60-` prefix gives it a priority that will override most system defaults.

```bash
nano ~/.config/fontconfig/conf.d/60-thai-fallback.conf
```

4.**Paste the Configuration**

Copy the entire XML and paste it into the text editor.

5.**Rebuild the Font Cache**

```bash
fc-cache -f -v
```

6.**Log Out and Log Back In**
