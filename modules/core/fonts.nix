{ pkgs, ... }:

{
  # Install system-wide fonts (JetBrains Mono Nerd Font for terminals and Inter for general UI)
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    inter

    # The monochrome cut of Noto Emoji, for the one place that asks for it by
    # name: the weather symbol in the shell's clock pill, patched to prefer it
    # in hosts/laptop/ambxst/weather-glyph.patch. Noto Color Emoji stays the
    # fallback everywhere else — it comes from fonts.enableDefaultPackages and
    # is what a chat message or a commit title should keep rendering with.
    noto-fonts-monochrome-emoji
  ];

  # Let an explicit request for that font actually reach it.
  #
  # Installing it was not enough. 60-generic.conf tags any pattern whose
  # language is und-zsye — that is, emoji — with color=true unless the pattern
  # has already said something about colour, and once that tag is on, a colour
  # font outranks even an exact family match. The symptom was flat: with the
  # font installed, `fc-match "Noto Emoji"` still answered "Noto Color Emoji",
  # so asking for it by name was a no-op and the shell's weather symbol went
  # on being painted by a font that carries its own palette and ignores the
  # colour asked for.
  #
  # Saying color=false up front is the "unless" that rule tests for, so it
  # leaves the pattern alone. Scoped to the one family deliberately: a plain
  # emoji request, which is every other emoji on the system, still resolves to
  # Noto Color Emoji.
  #
  # This lands in /etc/fonts/local.conf, which 51-local.conf pulls in — ahead
  # of 60-generic.conf, and that order is what makes it work.
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <match target="pattern">
        <test name="family" compare="eq"><string>Noto Emoji</string></test>
        <edit name="color" mode="assign"><bool>false</bool></edit>
      </match>
    </fontconfig>
  '';
}