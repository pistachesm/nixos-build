{ pkgs, ... }:

let
  wpctl = "${pkgs.wireplumber}/bin/wpctl";

  audio = command:
    "${pkgs.systemd}/bin/systemd-run --machine=fv@.host --user --collect ${wpctl} ${command}";
in
{
  services.actkbd = {
    enable = true;

    bindings = [
      # Subir volumen
      {
        keys = [ 115 ];
        events = [ "key" "rep" ];
        command = audio "set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+";
      }

      # Bajar volumen
      {
        keys = [ 114 ];
        events = [ "key" "rep" ];
        command = audio "set-volume @DEFAULT_AUDIO_SINK@ 5%-";
      }

      # Silenciar
      {
        keys = [ 113 ];
        events = [ "key" ];
        command = audio "set-mute @DEFAULT_AUDIO_SINK@ toggle";
      }
    ];
  };
}
