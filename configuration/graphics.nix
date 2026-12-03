{ ... }:
{
  hardware.graphics.enable = true;

  boot.extraModprobeConfig = ''
    options ttm pages_limit=3145728
    options ttm page_pool_size=3145728
  '';
}
