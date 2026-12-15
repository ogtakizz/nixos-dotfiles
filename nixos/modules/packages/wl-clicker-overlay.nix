final: prev: {
  wl-clicker = prev.wl-clicker.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace main.c \
        --replace-fail "event_name[strlen(event_name) - 1] = " \
                       "event_name[strcspn(event_name, \" \")] = "
    '';
  });
}
