{
  profile =
    { inputs, ... }:
    {
      modules = [ inputs.agenix.nixosModules.default ];
      users = {
        main = {
          user =
            { pkgs, ... }:
            {
              shell = pkgs.fish;
              isNormalUser = true;
              extraGroups = [ "wheel" ];
            };

          home =
            { pkgs, lib, ... }:
            {
              home = {
                packages = with pkgs; [
                  file
                  man-pages
                ];
                stateVersion = "26.05";
              };

              xdg.portal.enable = lib.mkForce false;

              programs = {
                btop.enable = true;
                dircolors.enable = true;
                direnv.enable = true;
                fish.enable = true;
                fzf.enable = true;
                git = {
                  enable = true;
                  settings = {
                    user = {
                      email = "ahmed@eyoun.net";
                      name = "Ahmed AbouEleyoun";
                    };
                  };
                  signing = {
                    key = "0xBE4B8ED05504D252";
                    signByDefault = true;
                  };
                };
                gpg.enable = true;
                helix = {
                  enable = true;
                  default = true;
                };
                lazydocker.enable = true;
                lazygit.enable = true;
                ripgrep.enable = true;
                yazi.enable = true;
              };

              services = {
                gpg-agent = {
                  enable = true;
                  enableSshSupport = true;
                  sshKeys = [ "854FFB39BA8E860C2AF77006410E69C81455868E" ];
                };
              };
            };
        };
      };
      monitors = [ ];
    };

  system =
    let
      domain = "eyoun.net";
    in
    {
      inputs,
      pkgs,
      lib,
      config,
      ...
    }:
    {
      boot = {
        initrd = {
          availableKernelModules = [
            "xhci_pci"
            "ehci_pci"
            "ahci"
            "usbhid"
            "usb_storage"
            "sd_mod"
          ];
        };
        kernelParams = [ "usbcore.autosuspend=-1" ];
        kernelModules = [ "kvm-intel" ];
        kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 25;
        zswap = {
          enable = true;
          compressor = "zstd";
          maxPoolPercent = 20;
          shrinkerEnabled = true;
        };
      };

      fileSystems = {
        "/" = {
          device = "/dev/disk/by-uuid/684b77a4-0f57-49a9-abc1-a487f3b45d17";
          fsType = "btrfs";
          options = [
            "compress=zstd"
            "noatime"
            "subvol=root"
          ];
        };
        "/nix" = {
          device = "/dev/disk/by-uuid/684b77a4-0f57-49a9-abc1-a487f3b45d17";
          fsType = "btrfs";
          options = [
            "compress=zstd"
            "noatime"
            "subvol=nix"
          ];
        };
        "/home" = {
          device = "/dev/disk/by-uuid/684b77a4-0f57-49a9-abc1-a487f3b45d17";
          fsType = "btrfs";
          options = [
            "compress=zstd"
            "noatime"
            "subvol=home"
          ];
        };
        "/swap" = {
          device = "/dev/disk/by-uuid/684b77a4-0f57-49a9-abc1-a487f3b45d17";
          fsType = "btrfs";
          options = [ "subvol=swap" ];
        };
        "/boot" = {
          device = "/dev/disk/by-uuid/12CE-A600";
          fsType = "vfat";
          options = [
            "fmask=0022"
            "dmask=0022"
          ];
        };
      };

      swapDevices = [ { device = "/swap/swapfile"; } ];

      nixpkgs = {
        hostPlatform = "x86_64-linux";
      };

      hardware = {
        enableRedistributableFirmware = true;
        cpu.intel.updateMicrocode = true;
        graphics = {
          enable = true;
          extraPackages = with pkgs; [ intel-media-driver ];
        };
      };

      users = {
        groups = {
          media = { };
        };
        users = {
          dovecot2.extraGroups = [ "acme" ];
          jellyfin.extraGroups = [ "media" ];
          nextcloud.extraGroups = [ "media" ];
          nginx.extraGroups = [ "acme" ];
          postfix.extraGroups = [ "acme" ];
        };
      };

      networking = {
        firewall = {
          allowPing = true;
          allowedTCPPorts = [
            25
            465
            587
            143
            993
            110
            995
            4190

            53

            80
            443

            6600
            8066

            22222
          ];
          allowedUDPPorts = [ 53 ];
        };
        hostName = "sclera";
        wireguard = {
          interfaces = {
            wg0 = {
              allowedIPsAsRoutes = false;
              ips = [ "10.0.0.2/24" ];
              mtu = 1280;
              peers = [
                {
                  publicKey = "7zNXWYSrDFltsRT06jAF0yAOkJTkL2qkSvwGbrtNGiE=";
                  endpoint = "0.0.0.0:3333";
                  allowedIPs = [ "0.0.0.0/0" ];
                  persistentKeepalive = 25;
                }
              ];
              privateKeyFile = "/etc/secrets/wireguard/privatekey";
            };
          };
        };
        interfaces.eno1 = {
          ipv4.addresses = [
            {
              address = "192.168.1.100";
              prefixLength = 24;
            }
          ];
        };
        defaultGateway = {
          address = "192.168.1.1";
          interface = "eno1";
        };
      };

      security = {
        acme = {
          acceptTerms = true;
          defaults.email = "ahmed@${domain}";
          certs = {
            "mail.${domain}" = {
              group = "acme";
              webroot = "/var/lib/acme/acme-challenge";
              reloadServices = [
                "postfix.service"
                "dovecot2.service"
                "nginx.service"
              ];
            };
          };
        };
      };

      systemd = {
        settings = {
          Manager.DefaultIPAccounting = true;
        };
        network = {
          networks = {
            "40-wg0" = {
              address = [ "10.0.0.2/24" ];
              matchConfig = {
                Name = "wg0";
              };
              routes = [
                {
                  Destination = "0.0.0.0/0";
                  Gateway = "10.0.0.1";
                  Table = 100;
                  PreferredSource = "10.0.0.2";
                }
              ];
              routingPolicyRules = [
                {
                  To = "10.0.0.0/8";
                  Table = "main";
                  Priority = 1000;
                }
                {
                  To = "192.168.0.0/16";
                  Table = "main";
                  Priority = 1000;
                }
                {
                  DestinationPort = 25;
                  IPProtocol = "tcp";
                  Table = 100;
                  Priority = 2000;
					}
                {
                  From = "10.0.0.2";
                  Table = 100;
                  Priority = 3000;
                }
              ];
            };
          };
        };
        services = {
          udp2raw-client = {
            after = [ "network.target" ];
            serviceConfig = {
              ExecStart = "${lib.getExe pkgs.udp2raw} -c -l 0.0.0.0:3333 -r 91.134.137.211:4096 -k \"FUCK_YOU_WE\" --raw-mode faketcp --cipher-mode xor --auth-mode simple -a";
              Restart = "always";
              RestartSec = 3;
              Type = "simple";
              User = "root";
            };
            wantedBy = [ "multi-user.target" ];
          };
        };
        tmpfiles.rules =
          let
            eyes-dark =
              pkgs.writeText "forgejo-eyes-dark.css"
                # css
                ''
                  @import "../chroma/dark.css";
                  @import "../codemirror/dark.css";
                  @import "../markup/dark.css";

                  :root {
                    --steel-900: #10161d;
                    --steel-850: #131a21;
                    --steel-800: #171e26;
                    --steel-750: #1d262f;
                    --steel-700: #242d38;
                    --steel-650: #2b3642;
                    --steel-600: #374351;
                    --steel-550: #445161;
                    --steel-500: #515f70;
                    --steel-450: #5f6e80;
                    --steel-400: #6d7d8f;
                    --steel-350: #7c8c9f;
                    --steel-300: #8c9caf;
                    --steel-250: #9dadc0;
                    --steel-200: #aebed0;
                    --steel-150: #c0cfe0;
                    --steel-100: #d2e0f0;
                    --is-dark-theme: true;
                    --color-primary: #fb923c;
                    --color-primary-contrast: #000;
                    --color-primary-dark-1: #fdba74;
                    --color-primary-dark-2: #fdba74;
                    --color-primary-dark-3: #fed7aa;
                    --color-primary-dark-4: #fed7aa;
                    --color-primary-light-1: #f97316;
                    --color-primary-light-2: #ea580c;
                    --color-primary-light-3: #c2410c;
                    --color-primary-light-4: #9a3412;
                    --color-primary-light-5: #9a3412;
                    --color-primary-light-6: #7c2d12;
                    --color-primary-light-7: #7c2d12;
                    --color-primary-alpha-10: #ea580c19;
                    --color-primary-alpha-20: #ea580c33;
                    --color-primary-alpha-30: #ea580c4b;
                    --color-primary-alpha-40: #ea580c66;
                    --color-primary-alpha-50: #ea580c80;
                    --color-primary-alpha-60: #ea580c99;
                    --color-primary-alpha-70: #ea580cb3;
                    --color-primary-alpha-80: #ea580ccc;
                    --color-primary-alpha-90: #ea580ce1;
                    --color-primary-hover: var(--color-primary-light-1);
                    --color-primary-active: var(--color-primary-light-2);
                    --color-secondary: var(--steel-700);
                    --color-secondary-dark-1: var(--steel-550);
                    --color-secondary-dark-2: var(--steel-500);
                    --color-secondary-dark-3: var(--steel-450);
                    --color-secondary-dark-4: var(--steel-400);
                    --color-secondary-dark-5: var(--steel-350);
                    --color-secondary-dark-6: var(--steel-300);
                    --color-secondary-dark-7: var(--steel-250);
                    --color-secondary-dark-8: var(--steel-200);
                    --color-secondary-dark-9: var(--steel-150);
                    --color-secondary-dark-10: var(--steel-100);
                    --color-secondary-dark-11: var(--steel-100);
                    --color-secondary-dark-12: var(--steel-100);
                    --color-secondary-dark-13: var(--steel-100);
                    --color-secondary-light-1: var(--steel-650);
                    --color-secondary-light-2: var(--steel-700);
                    --color-secondary-light-3: var(--steel-750);
                    --color-secondary-light-4: var(--steel-800);
                    --color-secondary-alpha-10: #2b364219;
                    --color-secondary-alpha-20: #2b364233;
                    --color-secondary-alpha-30: #2b36424b;
                    --color-secondary-alpha-40: #2b364266;
                    --color-secondary-alpha-50: #2b364280;
                    --color-secondary-alpha-60: #2b364299;
                    --color-secondary-alpha-70: #2b3642b3;
                    --color-secondary-alpha-80: #2b3642cc;
                    --color-secondary-alpha-90: #2b3642e1;
                    --color-secondary-hover: var(--color-secondary-light-1);
                    --color-secondary-active: var(--color-secondary-light-2);
                    /* console colors - used for actions console and console files */
                    --color-console-fg: #eeeff2;
                    --color-console-fg-subtle: #959cab;
                    --color-console-bg: #1f212b;
                    --color-console-border: #383c47;
                    --color-console-hover-bg: #ffffff16;
                    --color-console-active-bg: #454a57;
                    --color-console-menu-bg: #383c47;
                    --color-console-menu-border: #5c6374;
                    /* colors */
                    --color-red: #b91c1c;
                    --color-orange: #ea580c;
                    --color-yellow: #ca8a04;
                    --color-olive: #91a313;
                    --color-green: #15803d;
                    --color-teal: #0d9488;
                    --color-blue: #2563eb;
                    --color-violet: #7c3aed;
                    --color-purple: #9333ea;
                    --color-pink: #db2777;
                    --color-brown: #a47252;
                    --color-grey: var(--steel-500);
                    --color-black: #111827;
                    /* light variants */
                    --color-red-light: #dc2626;
                    --color-orange-light: #f97316;
                    --color-yellow-light: #eab308;
                    --color-olive-light: #839311;
                    --color-green-light: #16a34a;
                    --color-teal-light: #14b8a6;
                    --color-purple-light: #a855f7;
                    --color-pink-light: #db61a2;
                    --color-brown-light: #94674a;
                    --color-grey-light: var(--steel-300);
                    --color-black-light: #1f2937;
                    /* dark 1 variants produced via Sass scale-color(color, $lightness: -10%) */
                    --color-red-dark-1: #a71919;
                    --color-orange-dark-1: #d34f0b;
                    --color-yellow-dark-1: #b67c04;
                    --color-olive-dark-1: #839311;
                    --color-green-dark-1: #137337;
                    --color-teal-dark-1: #0c857a;
                    --color-violet-dark-1: #6a1feb;
                    --color-purple-dark-1: #8519e7;
                    --color-pink-dark-1: #c7216b;
                    --color-brown-dark-1: #94674a;
                    --color-black-dark-1: #0f1623;
                    /* dark 2 variants produced via Sass scale-color(color, $lightness: -20%) */
                    --color-red-dark-2: #941616;
                    --color-orange-dark-2: #bb460a;
                    --color-yellow-dark-2: #ca8a04;
                    --color-olive-dark-2: #91a313;
                    --color-green-dark-2: #15803d;
                    --color-teal-dark-2: #0a766d;
                    --color-violet-dark-2: #5c14d8;
                    --color-purple-dark-2: #7c3aed;
                    --color-pink-dark-2: #b11d5f;
                    --color-brown-dark-2: #a47252;
                    --color-black-dark-2: #111827;
                    /* ansi colors used for actions console and console files */
                    --color-ansi-black: #1d2328;
                    --color-ansi-red: #cc4848;
                    --color-ansi-green: #87ab63;
                    --color-ansi-yellow: #cc9903;
                    --color-ansi-blue: #3a8ac6;
                    --color-ansi-magenta: #d22e8b;
                    --color-ansi-cyan: #00918a;
                    --color-ansi-white: var(--color-console-fg-subtle);
                    --color-ansi-bright-black: #424851;
                    --color-ansi-bright-red: #d15a5a;
                    --color-ansi-bright-green: #93b373;
                    --color-ansi-bright-yellow: #eaaf03;
                    --color-ansi-bright-blue: #4e96cc;
                    --color-ansi-bright-magenta: #d74397;
                    --color-ansi-bright-cyan: #00b6ad;
                    --color-ansi-bright-white: var(--color-console-fg);
                    /* other colors */
                    --color-gold: #b1983b;
                    --color-white: #ffffff;
                    --color-pure-black: #000000;
                    --color-diff-removed-word-bg: #783030;
                    --color-diff-added-word-bg: #255c39;
                    --color-diff-removed-row-bg: #432121;
                    --color-diff-moved-row-bg: #825718;
                    --color-diff-added-row-bg: #1b3625;
                    --color-diff-removed-row-border: #783030;
                    --color-diff-moved-row-border: #a67a1d;
                    --color-diff-added-row-border: #255c39;
                    --color-diff-inactive: var(--steel-650);
                    --color-error-border: #783030;
                    --color-error-bg: #5f2525;
                    --color-error-bg-active: #783030;
                    --color-error-bg-hover: #783030;
                    --color-error-text: #fef2f2;
                    --color-success-border: #1f6e3c;
                    --color-success-bg: #1d462c;
                    --color-success-text: #aef0c2;
                    --color-warning-border: #a67a1d;
                    --color-warning-bg: #644821;
                    --color-warning-text: #fff388;
                    --color-info-border: #2e50b0;
                    --color-info-bg: #2a396b;
                    --color-info-text: var(--steel-100);
                    --color-red-badge: #b91c1c;
                    --color-red-badge-bg: #b91c1c22;
                    --color-red-badge-hover-bg: #b91c1c44;
                    --color-green-badge: #16a34a;
                    --color-green-badge-bg: #16a34a22;
                    --color-green-badge-hover-bg: #16a34a44;
                    --color-yellow-badge: #ca8a04;
                    --color-yellow-badge-bg: #ca8a0422;
                    --color-yellow-badge-hover-bg: #ca8a0444;
                    --color-orange-badge: #ea580c;
                    --color-orange-badge-bg: #ea580c22;
                    --color-orange-badge-hover-bg: #ea580c44;

                    /* A more declarative way for themes */
                    --thin-lightness: 0.68;
                    --regular-chroma: 0.19;
                    --hue-green: 145deg;
                    --hue-red: 27deg;
                    --hue-purple: 298deg;
                    --hue-violet: 293deg;
                    --hue-orange: 41deg;
                    --hue-blue: 260deg;

                    /* Ditto but when additional highlight is needed, e.g. on user interaction */
                    --thin-lightness-highlight: 0.75;
                    --color-thin-red-highlight: oklch(var(--thin-lightness-highlight) var(--regular-chroma) 27deg);

                    /* Background colors. WIP, currently only covers danger buttons */
                    --bg-lightness: 0.26;
                    --bg-chroma: 0.05;
                    --color-danger-bg: oklch(var(--bg-lightness) var(--bg-chroma) 27deg);

                    /* target-based colors */
                    --color-body: #000000;
                    --color-box-header: var(--steel-700);
                    --color-box-body: var(--steel-750);
                    --color-box-body-highlight: var(--steel-650);
                    --color-text-dark: #fff;
                    --color-text: var(--steel-100);
                    --color-text-light: var(--steel-150);
                    --color-text-light-1: var(--steel-150);
                    --color-text-light-2: var(--steel-200);
                    --color-text-light-3: var(--steel-200);
                    --color-footer: var(--steel-900);
                    --color-timeline: var(--steel-650);
                    --color-input-text: var(--steel-100);
                    --color-input-background: var(--steel-650);
                    --color-input-toggle-background: var(--steel-650);
                    --color-input-border: var(--steel-550);
                    --color-input-border-hover: var(--steel-450);
                    --color-header-wrapper: var(--steel-850);
                    --color-header-wrapper-transparent: #242d3800;
                    --color-light: #00000028;
                    --color-light-mimic-enabled: rgba(0, 0, 0, calc(40 / 255 * 222 / 255 / var(--opacity-disabled)));
                    --color-light-border: #ffffff28;
                    --color-hover: var(--steel-600);
                    --color-active: var(--steel-650);
                    --color-menu: var(--steel-700);
                    --color-card: var(--steel-700);
                    --fancy-card-bg: var(--steel-650);
                    --fancy-card-border: var(--steel-600);
                    --color-markup-table-row: #ffffff06;
                    --color-markup-code-block: var(--steel-800);
                    --color-markup-code-inline: var(--steel-850);
                    --color-button: var(--steel-600);
                    --color-code-bg: var(--steel-750);
                    --color-shadow: #00000060;
                    --color-secondary-bg: var(--steel-700);
                    --color-text-focus: #fff;
                    --color-expand-button: #3c404d;
                    --color-placeholder-text: var(--color-text-light-3);
                    --color-editor-line-highlight: var(--steel-700);
                    --color-project-board-bg: var(--color-secondary-light-3);
                    --color-project-board-dark-label: var(--color-text-light-3);
                    --color-caret: var(--color-text);
                    /* should ideally be --color-text-dark, see #15651 */
                    --color-reaction-bg: #ffffff12;
                    --color-reaction-active-bg: var(--color-primary-alpha-30);
                    --color-reaction-hover-bg: var(--color-primary-alpha-40);
                    --color-tooltip-text: #ffffff;
                    --color-tooltip-bg: #000000f0;
                    --color-nav-bg: var(--steel-900);
                    --color-nav-hover-bg: var(--steel-600);
                    --color-secondary-nav-bg: var(--color-body);
                    --color-label-text: #fff;
                    --color-label-bg: var(--steel-600);
                    --color-label-hover-bg: var(--steel-550);
                    --color-label-active-bg: var(--steel-500);
                    --color-label-bg-alt: var(--steel-550);
                    --color-accent: var(--color-primary-light-1);
                    --color-small-accent: var(--color-primary-light-5);
                    --color-highlight-fg: var(--color-primary-light-4);
                    --color-highlight-bg: var(--color-primary-alpha-20);
                    --color-overlay-backdrop: #080808c0;
                    --color-selection-bg: var(--steel-100);
                    --color-selection-fg: var(--color-pure-black);
                    /* pattern colors for image diff */
                    --checkerboard-color-1: #474747;
                    --checkerboard-color-2: #313131;
                    --color-indicator-offline: #a1a1aa;
                    --color-indicator-offline-20: #a1a1aa1a;
                    --color-indicator-idle: #16a34a;
                    --color-indicator-idle-20: #16a34a1a;
                    --color-indicator-active: #2185d0;
                    --color-indicator-active-20: #2185d033;
                    accent-color: var(--color-accent);
                    color-scheme: dark;
                  }
                  /* invert emojis that are hard to read otherwise */
                  .emoji[aria-label="check mark"],
                  .emoji[aria-label="currency exchange"],
                  .emoji[aria-label="TOP arrow"],
                  .emoji[aria-label="END arrow"],
                  .emoji[aria-label="ON! arrow"],
                  .emoji[aria-label="SOON arrow"],
                  .emoji[aria-label="heavy dollar sign"],
                  .emoji[aria-label="copyright"],
                  .emoji[aria-label="registered"],
                  .emoji[aria-label="trade mark"],
                  .emoji[aria-label="multiply"],
                  .emoji[aria-label="plus"],
                  .emoji[aria-label="minus"],
                  .emoji[aria-label="divide"],
                  .emoji[aria-label="curly loop"],
                  .emoji[aria-label="double curly loop"],
                  .emoji[aria-label="wavy dash"],
                  .emoji[aria-label="paw prints"],
                  .emoji[aria-label="musical note"],
                  .emoji[aria-label="musical notes"] {
                    filter: invert(100%) hue-rotate(180deg);
                  }
                  i.grey.icon.icon.icon.icon {
                    color: var(--steel-350) !important;
                  }
                  .ui.secondary.vertical.menu {
                    border-radius: 0.28571429rem !important;
                    overflow: hidden;
                  }
                  .ui.basic.primary.button.item {
                    background-color: var(--color-active) !important;
                    color: var(--color-text) !important;
                    box-shadow: none !important;
                  }
                  .ui.red.label.notification_count,
                  .ui.primary.label,
                  .ui.primary.labels .label {
                    background-color: var(--color-primary-light-3) !important;
                  }
                  .ui.labeled.icon.buttons > .button > .icon,
                  .ui.labeled.icon.button > .icon {
                    background-color: var(--color-light) !important;
                  }
                  #review-box .review-comments-counter {
                    background-color: var(--color-shadow) !important;
                    color: var(--color-white) !important;
                    margin-inline-start: 0.5em;
                  }
                  .ui.basic.labels .primary.label,
                  .ui.ui.ui.basic.primary.label {
                    color: var(--color-text-dark) !important;
                  }
                  .ui.yellow.label.pending-label {
                    color: var(--color-warning-text) !important;
                  }
                  .ui.basic.red.button {
                    background-color: var(--color-red);
                    color: var(--color-white);
                  }
                  .ui.basic.red.button:hover,
                  .ui.basic.red.button:focus {
                    background-color: var(--color-red-dark-1);
                    color: var(--color-white);
                  }
                  .ui.basic.red.button:active {
                    background-color: var(--color-red-dark-2);
                    color: var(--color-white);
                  }
                '';
          in
          [
            "d /var/spool/mail/vmail 0700 vmail vmail -"
            "d /var/spool/postfix/private 0700 postfix postfix -"
            "d /data/media 2770 root media - -"
            "d /var/lib/rspamd/dkim 0700 rspamd rspamd -"
            "d '${config.services.forgejo.customDir}/public' - forgejo forgejo - -"
            "d '${config.services.forgejo.customDir}/public/assets' - forgejo forgejo - -"
            "d '${config.services.forgejo.customDir}/public/assets/css' - forgejo forgejo - -"
            "C+ '${config.services.forgejo.customDir}/public/assets/css/eyes-dark.css' - forgejo forgejo - ${eyes-dark}"
          ];
      };

      nixpkgs.overlays = [
        (final: prev: {
          pihole-ftl = prev.pihole-ftl.overrideAttrs (oldAttrs: {
            NIX_CFLAGS_COMPILE = (oldAttrs.NIX_CFLAGS_COMPILE or "") + " -Wno-error";
          });
        })
      ];

      services = {
        openssh = {
          settings = {
            PasswordAuthentication = false;
          };
        };
        resolved = {
          enable = false;
        };
        knot-resolver = {
          enable = true;
          settings = {
            network.listen = [
              {
                interface = [ "127.0.0.1" ];
                port = 5335;
                kind = "dns";
              }
            ];
          };
        };
        pihole-ftl = {
          enable = true;
          settings = {
            dns = {
              upstreams = [
                "127.0.0.1#5335"
                "9.9.9.9"
              ];
            };
            misc = {
              dnsmasq_lines = [
                "local=/${domain}/"
                "address=/${domain}/192.168.1.100"
              ];
            };
          };
          lists = [
            {
              enabled = true;
              type = "block";
              url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.txt";
            }
          ];
        };
        pihole-web = {
          enable = true;
          ports = [ "8053" ];
        };
        fail2ban = {
          enable = true;
          bantime = "1h";
          bantime-increment = {
            enable = true;
            maxtime = "4w";
            overalljails = true;
          };
          ignoreIP = [
            "127.0.0.1/8"
            "::1"
            "192.168.1.0/24"
          ];
          jails = {
            dovecot = {
              settings = {
                enabled = true;
                filter = "dovecot[mode=aggressive]";
                backend = "systemd";
                journalmatch = "_SYSTEMD_UNIT=dovecot2.service";
                maxretry = 3;
                findtime = 600;
                bantime = 3600;
              };
            };
            postfix = {
              settings = {
                enabled = true;
                filter = "postfix[mode=aggressive]";
                backend = "systemd";
                journalmatch = "_SYSTEMD_UNIT=postfix.service";
                maxretry = 3;
                findtime = 600;
                bantime = 3600;
              };
            };
            nginx-bad-request.settings = {
              enabled = true;
              filter = "nginx-bad-request";
              backend = "auto";
              logpath = "/var/log/nginx/access.log";
              maxretry = 5;
              findtime = 600;
              bantime = 3600;
              action = "iptables-multiport[name=HTTP, port=\"http,https\"]";
            };
            nginx-botsearch.settings = {
              enabled = true;
              filter = "nginx-botsearch";
              backend = "auto";
              logpath = "/var/log/nginx/access.log";
              maxretry = 3;
              findtime = 300;
              bantime = 86400;
              action = "iptables-multiport[name=HTTP, port=\"http,https\"]";
            };
            nginx-forbidden.settings = {
              enabled = true;
              filter = "nginx-forbidden";
              backend = "systemd";
              journalmatch = "_SYSTEMD_UNIT=nginx.service";
              maxretry = 10;
              findtime = 600;
              bantime = 3600;
              action = "iptables-multiport[name=HTTP, port=\"http,https\"]";
            };
            nginx-http-auth.settings = {
              enabled = true;
              filter = "nginx-http-auth";
              backend = "systemd";
              journalmatch = "_SYSTEMD_UNIT=nginx.service";
              maxretry = 10;
              findtime = 600;
              bantime = 3600;
              action = "iptables-multiport[name=HTTP, port=\"http,https\"]";
            };
            nginx-limit-req.settings = {
              enabled = true;
              filter = "nginx-limit-req";
              backend = "systemd";
              journalmatch = "_SYSTEMD_UNIT=nginx.service";
              maxretry = 5;
              findtime = 600;
              bantime = 3600;
              action = "iptables-multiport[name=HTTP, port=\"http,https\"]";
            };
          };
        };
        dovecot2 = {
          enable = true;
          settings = {
            dovecot_config_version = "2.4.5";
            dovecot_storage_version = "2.4.5";

            mail_uid = "vmail";
            mail_gid = "vmail";

            ssl = true;
            ssl_server_cert_file = "${config.security.acme.certs."mail.${domain}".directory}/fullchain.pem";
            ssl_server_key_file = "${config.security.acme.certs."mail.${domain}".directory}/key.pem";
            ssl_server_ca_file = "${config.security.acme.certs."mail.${domain}".directory}/chain.pem";

            "namespace inbox" = {
              inbox = true;
              separator = "/";
              mail_driver = "maildir";
              mail_path = "~/Maildir";
              "mailbox All" = {
                auto = "create";
                special_use = "\\All";
              };
              "mailbox Archive" = {
                auto = "create";
                special_use = "\\Archive";
              };
              "mailbox Drafts" = {
                auto = "create";
                special_use = "\\Drafts";
              };
              "mailbox Flagged" = {
                auto = "create";
                special_use = "\\Flagged";
              };
              "mailbox Junk" = {
                auto = "create";
                special_use = "\\Junk";
                autoexpunge = "60d";
              };
              "mailbox Sent" = {
                auto = "create";
                special_use = "\\Sent";
              };
              "mailbox Trash" = {
                auto = "create";
                special_use = "\\Trash";
                autoexpunge = "60d";
              };
            };

            "userdb static" = {
              fields = {
                uid = "vmail";
                gid = "vmail";
                home = "/var/spool/mail/vmail/%{user | domain}/%{user | username}";
              };
            };

            "passdb passwd-file" = {
              driver = "passwd-file";
              passwd_file_path = config.age.secrets.dovecot-passwd.path;
            };

            auth_username_format = "%{user | lower}";
            auth_mechanisms = [
              "plain"
              "login"
            ];

            protocols = [
              "imap"
              "lmtp"
            ];

            "protocol lmtp" = {
              mail_plugins = [ "sieve" ];
            };

            "service lmtp" = {
              "unix_listener /var/spool/postfix/private/dovecot-lmtp" = {
                user = "postfix";
                group = "postfix";
                mode = "0600";
              };
            };

            "service auth" = {
              "unix_listener /var/spool/postfix/private/auth" = {
                user = "postfix";
                group = "postfix";
                mode = "0600";
              };
            };

            sieve_global_extensions = [
              "fileinto"
              "mailbox"
              "imap4flags"
            ];
            "sieve_script spamfilter" = {
              type = "before";
              driver = "file";
              path = pkgs.writeText "spamfilter.sieve" ''
                require ["fileinto", "mailbox", "imap4flags"];

                if header :contains "X-Spam-Flag" "YES" {
                  fileinto :create "Junk";
                  stop;
                }
              '';
            };
          };
        };
        postfix = {
          enable = true;
          enableSubmission = true;
          enableSubmissions = true;
          hostname = "mail.${domain}";
          domain = domain;
          mapFiles.vmailbox = pkgs.writeText "vmailbox" ''
            ahmed@${domain} OK
          '';
          settings.main = {
            smtpd_tls_chain_files = [
              "${config.security.acme.certs."mail.${domain}".directory}/key.pem"
              "${config.security.acme.certs."mail.${domain}".directory}/fullchain.pem"
            ];
            smtpd_tls_auth_only = "yes";

            virtual_transport = "lmtp:unix:/var/spool/postfix/private/dovecot-lmtp";
            virtual_mailbox_domains = [ domain ];
            virtual_mailbox_maps = [ "hash:/var/lib/postfix/conf/vmailbox" ];

            smtpd_sasl_type = "dovecot";
            smtpd_sasl_path = "/var/spool/postfix/private/auth";
            smtpd_sasl_auth_enable = "yes";
            smtpd_sasl_security_options = "noanonymous";

            smtpd_relay_restrictions = [
              "permit_sasl_authenticated"
              "defer_unauth_destination"
            ];
            smtpd_recipient_restrictions = [
              "permit_mynetworks"
              "permit_sasl_authenticated"
              "reject_unauth_destination"
            ];
          };
        };
        postfix-tlspol = {
          enable = true;
          configurePostfix = true;
          settings.dns.address = "127.0.0.1:5335";
        };
        rspamd = {
          enable = true;
          postfix.enable = true;
          locals = {
            "options.inc".text = ''
              dns {
                nameservers = [ "127.0.0.1:5335" ];
                enable_dnssec = true;
              }
            '';
            "redis.conf".text = ''
              servers = "${config.services.redis.servers.rspamd.unixSocket}";
            '';
            "classifier-bayes.conf".text = ''
              backend = "redis";
              autolearn = true;
            '';
            "dkim_signing.conf".text = ''
              selector = "mail";
              domain = "${domain}";
              path = "/var/lib/rspamd/dkim/$domain.$selector.key";
            '';
            "antivirus.conf".text = ''
              clamav {
                type = "clamav";
                servers = "/run/clamav/clamd.ctl";
                symbol = "CLAM_VIRUS";
                action = "reject";
                scan_mime_parts = true;
                log_clean = true;
                max_size = 25000000;
              }
            '';
          };
        };
        clamav = {
          daemon = {
            enable = true;
            settings = {
              LogClean = true;
              MaxScanSize = "25M";
              MaxFileSize = "20M";
            };
          };
          updater.enable = true;
        };
        redis = {
          servers = {
            rspamd = {
              enable = true;
              port = 0;
              user = config.services.rspamd.user;
            };
          };
        };
        nginx = {
          enable = true;
          recommendedTlsSettings = true;
          recommendedProxySettings = true;
          commonHttpConfig = ''
            map $http_user_agent $clanker_ua {
              default 0;
              "~*GPTBot" 1;
              "~*ChatGPT-User" 1;
              "~*OAI-SearchBot" 1;
              "~*ClaudeBot" 1;
              "~*Claude-SearchBot" 1;
              "~*Claude-User" 1;
              "~*PerplexityBot" 1;
              "~*Perplexity-User" 1;
              "~*Google-CloudVertexBot" 1;
              "~*Google-Extended" 1;
              "~*Applebot-Extended" 1;
              "~*meta-externalagent" 1;
              "~*meta-externalfetcher" 1;
              "~*FacebookBot" 1;
              "~*Bytespider" 1;
              "~*CCBot" 1;
              "~*Amazonbot" 1;
              "~*DuckAssistBot" 1;
              "~*MistralAI-User" 1;
            }
            limit_req_zone $binary_remote_addr zone=req:10m rate=300r/m;
            limit_conn_zone $binary_remote_addr zone=conn:10m;
            limit_req zone=req burst=300 nodelay;
            limit_conn conn 100;
            limit_req_status 429;
            limit_conn_status 429;

            log_format main_ext '$remote_addr - $remote_user [$time_local] '
                    '"$request" $status $body_bytes_sent '
                    '"$http_referer" "$http_user_agent" '
                    'req_len=$request_length '
                    'bytes_sent=$bytes_sent '
                    'up_addr="$upstream_addr" '
                    'up_status="$upstream_status" '
                    'up_sent="$upstream_bytes_sent" '
                    'up_recv="$upstream_bytes_received" '
                    'rt=$request_time '
                    'done="$request_completion"';
            access_log /var/log/nginx/access.log main_ext;
          '';
          virtualHosts = {
            "${domain}" = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
              globalRedirect = "ahmed.${domain}";
            };
            "ahmed.${domain}" = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
              root = "/var/lib/ahmed/dist";
            };
            "dns.${domain}" = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                allow 192.168.1.0/24;
                deny all;
                if ($clanker_ua = 1) { return 403; }
              '';
              locations."/" = {
                proxyPass = "http://localhost:${config.services.pihole-web.ports}";
              };
            };
            ${config.services.forgejo.settings.server.DOMAIN} = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
              locations."/" = {
                proxyPass = "http://localhost:${toString config.services.forgejo.settings.server.HTTP_PORT}";
                proxyWebsockets = true;
                extraConfig = ''
                  client_max_body_size 512M;
                '';
              };
            };
            ${config.services.nextcloud.hostName} = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                allow 192.168.1.0/24;
                deny all;
                if ($clanker_ua = 1) { return 403; }
              '';
            };
            "media.${domain}" = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
              locations."/" = {
                proxyPass = "http://localhost:8096";
                proxyWebsockets = true;
              };
            };
            "mta-sts.${domain}" = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
              locations = {
                "=/.well-known/mta-sts.txt" = {
                  alias = pkgs.writeText "mta-sts.txt" ''
                    version: STSv1
                    mode: testing
                    mx: mail.${domain}
                    max_age: 86400
                  '';
                };
                "/" = {
                  return = 404;
                };
              };
            };
            "photos.${domain}" = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
              locations."/" = {
                proxyPass = "http://localhost:${toString config.services.immich.port}";
                proxyWebsockets = true;
                extraConfig = ''
                  client_max_body_size 50G;
                  proxy_read_timeout 600s;
                  proxy_send_timeout 600s;
                  send_timeout 600s;
                '';
              };
            };
            ${config.services.onlyoffice.hostname} = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
            };
            ${config.services.grafana.settings.server.domain} = {
              forceSSL = true;
              enableACME = true;
              extraConfig = ''
                if ($clanker_ua = 1) { return 403; }
              '';
              locations."/" = {
                proxyPass = "http://localhost:${toString config.services.grafana.settings.server.http_port}";
                proxyWebsockets = true;
              };
            };
          };
        };
        postgresql = {
          enable = true;
          package = pkgs.postgresql_18;
          settings = {
            shared_preload_libraries = [ "vchord.so" ];
          };
          extensions = with pkgs.postgresql18Packages; [
            pgvector
            vectorchord
          ];
        };
        ncps = { };
        forgejo = {
          enable = true;
          package = pkgs.forgejo;
          lfs.enable = true;
          settings = {
            server = {
              DOMAIN = "git.${domain}";
              ROOT_URL = "https://git.${domain}/";
              HTTP_ADDR = "localhost";
              HTTP_PORT = 10002;
              SSH_PORT = builtins.head config.services.openssh.ports;
              SSH_DOMAIN = domain;
              START_SSH_SERVER = false;
              LANDING_PAGE = "explore";
            };
            service = {
              DISABLE_REGISTRATION = true;
            };
            repository = {
              ENABLE_PUSH_CREATE_USER = true;
            };
            actions = {
              ENABLED = false;
            };
            ui = {
              # DEFAULT_THEME = "eyes-dark";
              THEMES = "forgejo-auto,forgejo-light,forgejo-dark,eyes-dark";
            };
          };
          database.type = "postgres";
        };
        nextcloud = {
          enable = true;
          package = pkgs.nextcloud35;
          hostName = "cloud.${domain}";
          https = true;
          secretFile = config.age.secrets."nextcloud-secrets.json".path;
          config = {
            adminpassFile = config.age.secrets.nextcloud-admin-pass.path;
            dbtype = "pgsql";
          };
          extraApps = {
            inherit (config.services.nextcloud.package.packages.apps)
              calendar
              contacts
              mail
              notes
              onlyoffice
              ;
          };
          extraAppsEnable = true;
          database = {
            createLocally = true;
          };
        };
        onlyoffice = {
          enable = true;
          hostname = "office.${domain}";
          jwtSecretFile = config.age.secrets.onlyoffice-jwt.path;
          securityNonceFile = config.age.secrets.onlyoffice-nonce.path;
        };
        immich = {
          enable = true;
          accelerationDevices = null;
          settings = {
            backup.enabled = false;
            storageTemplate = {
              enabled = true;
              template = "{{y}}/{{MM}}/{{dd}}/{{filename}}";
            };
          };
        };
        jellyfin = {
          enable = true;
        };
        prometheus = {
          enable = true;
          listenAddress = "127.0.0.1";
          exporters = {
            node = {
              enable = true;
              listenAddress = "127.0.0.1";
            };
            process = {
              enable = true;
              listenAddress = "127.0.0.1";
              settings.process_names = [
                {
                  name = "{{.Comm}}";
                  cmdline = [ ".+" ];
                }
              ];
            };
            systemd = {
              enable = true;
              listenAddress = "127.0.0.1";
              extraFlags = [ "--systemd.collector.enable-ip-accounting" ];
            };
          };
          scrapeConfigs = [
            {
              job_name = "node";
              static_configs = [
                {
                  targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.node.port}" ];
                }
              ];
            }
            {
              job_name = "process";
              static_configs = [
                {
                  targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.process.port}" ];
                }
              ];
            }
            {
              job_name = "systemd";
              static_configs = [
                {
                  targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.systemd.port}" ];
                }
              ];
            }

          ];
        };
        pipewire = {
          enable = true;
          pulse.enable = true;
        };
        grafana = {
          enable = true;
          settings = {
            server = {
              http_addr = "127.0.0.1";
              enforce_domain = true;
              enable_gzip = true;
              domain = "monitoring.${domain}";
            };
            security = {
              secret_key = config.age.secrets.grafana-secret-key.path;
            };
            analytics.reporting_enabled = false;
          };
          provision = {
            datasources.settings.datasources = [
              {
                name = "Prometheus";
                type = "prometheus";
                url = "http://127.0.0.1:${toString config.services.prometheus.port}";
                isDefault = true;
              }
            ];
          };
        };
      };

      environment = {
        systemPackages = with pkgs; [
          gnupg
          openvino
          dovecot_pigeonhole
        ];
      };

      age = {
        secrets = {
          dovecot-passwd = {
            file = ../secrets/dovecot-passwd.age;
            owner = "dovecot2";
            group = "dovecot2";
          };
          grafana-secret-key = {
            file = ../secrets/grafana-secret-key.age;
            owner = "grafana";
            group = "grafana";
          };
          nextcloud-admin-pass = {
            file = ../secrets/nextcloud-admin-pass.age;
            owner = "nextcloud";
            group = "nextcloud";
          };
          "nextcloud-secrets.json" = {
            file = ../secrets/nextcloud-secrets.json.age;
            owner = "nextcloud";
            group = "nextcloud";
          };
          onlyoffice-jwt = {
            file = ../secrets/onlyoffice-jwt.age;
            owner = "onlyoffice";
            group = "onlyoffice";
          };
          onlyoffice-nonce = {
            file = ../secrets/onlyoffice-nonce.age;
            owner = "onlyoffice";
            group = "onlyoffice";
            mode = "0440";
          };
        };
      };

      system.stateVersion = "26.05";
    };
}
