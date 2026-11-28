local M = {
  "epwalsh/pomo.nvim",
  version = "*",
  lazy = true,
  cmd = { "TimerStart", "TimerRepeat", "TimerSession", "TimerStop", "TimerPause", "TimerResume" },
  keys = {
    { "<leader>pc4", "<cmd>TimerSession coding4<CR>", desc = "Pomodoro 30/10n, 4x sessions" },
    { "<leader>pc2", "<cmd>TimerSession coding2<CR>", desc = "Pomodoro 50/10, 2x sessions" },
    { "<leader>pd", "<cmd>TimerSession pomodoro<CR>", desc = "Pomodoro Default" },
    { "<leader>ps", "<cmd>TimerStop<CR>",             desc = "Hentikan Pomodoro" },
    { "<leader>pp", "<cmd>TimerPause<CR>",            desc = "Pause Pomodoro" },
    { "<leader>pr", "<cmd>TimerResume<CR>",           desc = "Lanjutkan Pomodoro" },
    { "<leader>pw", "<cmd>TimerShow<CR>",             desc = "Lihat Pomodoro Aktif" },
    { "<leader>ph", "<cmd>TimerHide<CR>",             desc = "Sembunyikan Pomodoro Aktif" },
  },
  dependencies = {
    "rcarriga/nvim-notify",
  },
}

function M.config()
  local current_notification = nil

  local function play_sound(type)
    local total_bip = 2
    local jeda = 800
    local sound_dir = vim.fn.stdpath("config") .. "/lua/user"

    if vim.fn.has("win32") == 0 and vim.fn.has("macunix") == 0 then
      vim.fn.system("pkill mpv")
    end

    if vim.fn.has("win32") == 1 or vim.fn.has("wsl") == 1 then
      local cmd = ""
      if type == "start" then
        cmd = string.format("(New-Object Media.SoundPlayer('%s/start.wav')).PlaySync()", sound_dir)
      elseif type == "done" then
        cmd = string.format("1..%d | ForEach-Object { (New-Object Media.SoundPlayer('%s/ongoing.wav')).PlaySync(); Start-Sleep -Milliseconds %d }", total_bip, sound_dir, jeda)
      elseif type == "stop" then
        cmd = string.format("(New-Object Media.SoundPlayer('%s/stop.wav')).PlaySync()", sound_dir)
        vim.fn.jobstart({"powershell.exe", "-Command", cmd}, {detach = true})
      end
      current_audio_job = vim.fn.jobstart({"powershell.exe", "-Command", cmd}, {detach = true})

    elseif vim.fn.has("macunix") == 1 then
      local cmd = ""
      if type == "start" then
        cmd = string.format("afplay %s/start.wav", sound_dir)
      elseif type == "done" then
        cmd = string.format("for i in ( 1..%d ); do afplay %s/ongoing.wav; sleep %.2f; done", total_bip, sound_dir, jeda / 1000)
      elseif type == "stop" then
        cmd = string.format("afplay %s/stop.wav", sound_dir)
      end
      current_audio_job = vim.fn.jobstart({"zsh", "-c", cmd}, {detach = true})

    else
      local cmd = ""
      if type == "start" then
        cmd = string.format("mpv --volume=150 %s/start.wav > /dev/null 2>&1", sound_dir)
      elseif type == "done" then
        cmd = string.format("for i in $(seq 1 %d); do mpv --volume=150 %s/ongoing.wav > /dev/null 2>&1; sleep %.2f; done", total_bip, sound_dir, jeda / 1000)
      elseif type == "stop" then
        cmd = string.format("mpv --volume=150 %s/stop.wav > /dev/null 2>&1", sound_dir)
      end
      current_audio_job = vim.fn.jobstart({"sh", "-c", cmd}, {detach = true})
    end
  end

  require("pomo").setup({
    sessions = {
      coding4 = {
        { name = "Fokus 1", duration = "30m" },
        { name = "Break 1", duration = "10m" },

        {name = "Fokus 2", duration = "30m"},
        {name = "Break 2", duration = "11m"},

        {name = "Fokus 3", duration = "30m"},
        {name = "Break 3", duration = "12m"},

        {name = "Fokus 4", duration = "30m"},
      },
      coding2 = {
        { name = "Fokus 1", duration = "50m" },
        { name = "Break 1", duration = "10m" },

        {name = "Fokus 2", duration = "50m"},
      },
      pomodoro = {
        {name = "Fokus 1", duration = "25m"},
        {name = "Break 1", duration = "5m"},

        {name = "Fokus 2", duration = "25m"},
        {name = "Break 2", duration = "5m"},

        {name = "Fokus 3", duration = "25m"},
        {name = "Break 3", duration = "5m"},

        {name = "Fokus 4", duration = "25m"},
      }
    },

    notifiers = {
      {
        init = function(timer)
          local CustomNotifier = {}
          local notify = require("notify")

          function CustomNotifier:start()
            if current_notification then
              notify.dismiss(current_notification)
            end

            local nama_sesi = timer.name:lower()

            if string.find(nama_sesi, "break") then
              play_sound("done")
              current_notification = notify(string.format("Break: %s", timer.name), "warn", {
                title = "☕ Break!",
                timeout = 4000,
              })
            else
              play_sound("start")
              current_notification = notify(string.format("Fokus: %s", timer.name), "info", {
                title = "🍅 Mulai!",
                timeout = 4000,
              })
            end
          end

          function CustomNotifier:tick(time_left) end

          function CustomNotifier:done() end

          function CustomNotifier:stop()
            play_sound("stop")

            if current_notification then
              notify.dismiss(current_notification)
            end

            notify("Pomodoro Dihentikan", "error", {
              title = "⏹️ Pomodoro",
              timeout = 3000
            })
          end

          return CustomNotifier
        end,
      },
    },
  })
end

return M
