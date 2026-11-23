{lib, ...}: {
  flake.modules.nixos.watt = {config, ...}: {
    systemd.services.watt.environment.WATT_CONFIG = "${config.environment.etc."watt.toml".source}";

    services = {
      tlp.enable = lib.mkForce false;
      thermald.enable = lib.mkForce false;
      watt = {
        enable = true;
        settings = {
          rule = [
            {
              name = "default-balanced";
              priority = 0;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "balance-performance";};
                  "then" = "balance-performance";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "balance_performance";};
                  "then" = "balance_performance";
                };
                governor = {first-available-governor = ["schedutil" "powersave"];};
              };
            }
            {
              name = "plugged-in-platform-profile";
              priority = 10;
              "if" = {not = "?discharging";};
              power = {
                platform-profile = {
                  "if" = {is-platform-profile-available = "balanced";};
                  "then" = "balanced";
                };
              };
            }
            {
              name = "battery-balanced";
              priority = 20;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "balance-performance";};
                  "then" = "balance-performance";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "power";};
                  "then" = "power";
                };
                frequency-mhz-maximum = {
                  "if" = "?frequency-available";
                  "then" = 1800.0;
                };
                frequency-mhz-minimum = {
                  "if" = "?frequency-available";
                  "then" = "$cpu-frequency-minimum";
                };
                governor = {
                  "if" = {is-governor-available = "powersave";};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = false;
                };
              };
              "if" = "?discharging";
            }
            {
              name = "discharging-battery-conservation";
              priority = 30;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "power";};
                  "then" = "power";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "power";};
                  "then" = "power";
                };
                frequency-mhz-maximum = {
                  "if" = "?frequency-available";
                  "then" = 2000.0;
                };
                governor = {
                  "if" = {is-governor-available = "powersave";};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = false;
                };
              };
              "if" = {
                all = [
                  "?discharging"
                  {
                    is-less-than = 0.5;
                    value = "%power-supply-charge";
                  }
                ];
              };
              power = {
                platform-profile = {
                  "if" = {is-platform-profile-available = "low-power";};
                  "then" = "low-power";
                };
              };
            }
            {
              name = "extended-idle-power-saving";
              priority = 40;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "power";};
                  "then" = "power";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "power";};
                  "then" = "power";
                };
                frequency-mhz-maximum = {
                  "if" = "?frequency-available";
                  "then" = 1600.0;
                };
                governor = {
                  "if" = {is-governor-available = "powersave";};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = false;
                };
              };
              "if" = {
                is-more-than = 300.0;
                value = "$cpu-idle-seconds";
              };
            }
            {
              name = "low-activity-power-saving";
              priority = 50;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "power";};
                  "then" = "power";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "power";};
                  "then" = "power";
                };
                governor = {
                  "if" = {is-governor-available = "powersave";};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = false;
                };
              };
              "if" = {
                all = [
                  {
                    is-less-than = 0.2;
                    value = {cpu-usage-since = "10sec";};
                  }
                  {
                    is-more-than = 60.0;
                    value = "$cpu-idle-seconds";
                  }
                ];
              };
            }
            {
              name = "moderate-load-balanced-performance";
              priority = 60;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "balance-performance";};
                  "then" = "balance-performance";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "balance_performance";};
                  "then" = "balance_performance";
                };
                governor = {first-available-governor = ["schedutil" "powersave"];};
              };
              "if" = {
                all = [
                  {
                    is-more-than = 0.4;
                    value = {cpu-usage-since = "5sec";};
                  }
                  {
                    is-less-than = 0.8;
                    value = {cpu-usage-since = "5sec";};
                  }
                ];
              };
            }
            {
              name = "plugged-in-performance";
              priority = 70;
              cpu = {
                energy-perf-bias = {
                  "if" = {all = [{not = {is-driver-loaded = "intel_pstate";};} {is-energy-perf-bias-available = "balance-performance";}];};
                  "then" = "balance-performance";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "performance";};
                  "then" = "performance";
                };
                governor = {
                  "else" = {
                    "if" = {is-governor-available = "performance";};
                    "then" = "performance";
                  };
                  "if" = {all = [{is-driver-loaded = "intel_pstate";} {is-energy-performance-preference-available = "performance";}];};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = true;
                };
              };
              "if" = {
                all = [
                  {not = "?discharging";}
                  {
                    is-more-than = 0.1;
                    value = {cpu-usage-since = "1sec";};
                  }
                  {
                    is-less-than = 80.0;
                    value = "$cpu-temperature";
                  }
                ];
              };
            }
            {
              name = "high-load-performance-sustainance";
              priority = 80;
              cpu = {
                energy-perf-bias = {
                  "if" = {all = [{not = {is-driver-loaded = "intel_pstate";};} {is-energy-perf-bias-available = "performance";}];};
                  "then" = "performance";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "performance";};
                  "then" = "performance";
                };
                governor = {
                  "else" = {
                    "if" = {is-governor-available = "performance";};
                    "then" = "performance";
                  };
                  "if" = {all = [{is-driver-loaded = "intel_pstate";} {is-energy-performance-preference-available = "performance";}];};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = true;
                };
              };
              "if" = {
                all = [
                  {
                    is-more-than = 0.8;
                    value = {cpu-usage-since = "2sec";};
                  }
                  {
                    is-less-than = 30.0;
                    value = "$cpu-idle-seconds";
                  }
                  {
                    is-less-than = 75.0;
                    value = "$cpu-temperature";
                  }
                ];
              };
            }
            {
              name = "critical-battery-preservation";
              priority = 90;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "power";};
                  "then" = "power";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "power";};
                  "then" = "power";
                };
                governor = {
                  "if" = {is-governor-available = "powersave";};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = false;
                };
              };
              "if" = {
                all = [
                  "?discharging"
                  {
                    is-less-than = 0.3;
                    value = "%power-supply-charge";
                  }
                ];
              };
              power = {
                platform-profile = {
                  "if" = {is-platform-profile-available = "low-power";};
                  "then" = "low-power";
                };
              };
            }
            {
              name = "emergency-thermal-protection";
              priority = 100;
              cpu = {
                energy-perf-bias = {
                  "if" = {is-energy-perf-bias-available = "power";};
                  "then" = "power";
                };
                energy-performance-preference = {
                  "if" = {is-energy-performance-preference-available = "power";};
                  "then" = "power";
                };
                frequency-mhz-maximum = {
                  "if" = "?frequency-available";
                  "then" = 2000.0;
                };
                governor = {
                  "if" = {is-governor-available = "powersave";};
                  "then" = "powersave";
                };
                turbo = {
                  "if" = "?turbo-available";
                  "then" = false;
                };
              };
              "if" = {
                is-more-than = 85.0;
                value = "$cpu-temperature";
              };
            }
          ];
        };
      };
    };
  };
}
