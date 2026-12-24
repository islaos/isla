# islaOS's audio: PipeWire for every client, with the realtime priority it asks RTKit for.
{
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
}
