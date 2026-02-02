using System;
using System.Timers;

namespace GetUp.Desktop.Services;

public sealed class ReminderEngine : IDisposable
{
    private readonly object _sync = new();
    private readonly Timer _timer;

    private TimeSpan _reminderInterval;
    private TimeSpan _snoozeInterval;
    private TimeSpan _remaining;

    private bool _isRunning;
    private bool _isAwaitingUser;

    public ReminderEngine(TimeSpan reminderInterval, TimeSpan snoozeInterval)
    {
        _reminderInterval = reminderInterval;
        _snoozeInterval = snoozeInterval;
        _remaining = reminderInterval;

        _timer = new Timer(1000);
        _timer.AutoReset = true;
        _timer.Elapsed += (_, _) => OnTick();
    }

    public event EventHandler<TimeSpan>? RemainingChanged;
    public event EventHandler? AlertDue;

    public void UpdateIntervals(TimeSpan reminderInterval, TimeSpan snoozeInterval)
    {
        lock (_sync)
        {
            _reminderInterval = reminderInterval;
            _snoozeInterval = snoozeInterval;
            if (!_isAwaitingUser)
            {
                _remaining = _reminderInterval;
            }
        }

        RemainingChanged?.Invoke(this, GetRemaining());
    }

    public void Start()
    {
        lock (_sync)
        {
            if (_isRunning)
            {
                return;
            }

            _isRunning = true;
            _isAwaitingUser = false;
            _remaining = _reminderInterval;
            _timer.Start();
        }

        RemainingChanged?.Invoke(this, GetRemaining());
    }

    public void Snooze()
    {
        lock (_sync)
        {
            _isAwaitingUser = false;
            _remaining = _snoozeInterval;
            if (_isRunning)
            {
                _timer.Start();
            }
        }

        RemainingChanged?.Invoke(this, GetRemaining());
    }

    public void Reset()
    {
        lock (_sync)
        {
            _isAwaitingUser = false;
            _remaining = _reminderInterval;
            if (_isRunning)
            {
                _timer.Start();
            }
        }

        RemainingChanged?.Invoke(this, GetRemaining());
    }

    public TimeSpan GetRemaining()
    {
        lock (_sync)
        {
            return _remaining;
        }
    }

    private void OnTick()
    {
        TimeSpan remaining;
        bool shouldAlert;

        lock (_sync)
        {
            if (!_isRunning || _isAwaitingUser)
            {
                return;
            }

            _remaining = _remaining - TimeSpan.FromSeconds(1);
            if (_remaining < TimeSpan.Zero)
            {
                _remaining = TimeSpan.Zero;
            }

            remaining = _remaining;
            shouldAlert = remaining <= TimeSpan.Zero;

            if (shouldAlert)
            {
                _isAwaitingUser = true;
                _timer.Stop();
            }
        }

        RemainingChanged?.Invoke(this, remaining);

        if (shouldAlert)
        {
            AlertDue?.Invoke(this, EventArgs.Empty);
        }
    }

    public void Stop()
    {
        lock (_sync)
        {
            _isRunning = false;
            _isAwaitingUser = false;
            _timer.Stop();
        }
    }

    public void Dispose()
    {
        Stop();
        _timer.Dispose();
    }
}
