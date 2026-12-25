{ pkgs, ... }:

{

  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;

    settings = {
      apply_cgroup = false;
      cgroup_load = false;
      cgroup_realtime_workaround = false;
      apply_nice = true;
      apply_ioclass = true;
      apply_ionice = true;
      apply_oom_score_adj = false;
      apply_sched = false;
      rule_load = true;
      type_load = true;
      log_applied_rule = false;
      loglevel = "warn";
    };
  };

}
