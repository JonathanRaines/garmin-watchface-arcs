import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;
import Toybox.Time.Gregorian;
import Toybox.Time;
import Toybox.Position;
import Toybox.Weather;

class ArcsView extends WatchUi.WatchFace {
    
    private const DIAMETERS = [115, 100, 85, 70, 55]; 
    private const SECONDS_PER_HALF_DAY = Gregorian.SECONDS_PER_DAY / 2;
    private const PEN_WIDTH = 10;
    private var centerX = null;
    private var centerY = null;
    private var isSleep = true; 
    private var cachedYear = null;
    private var yearStart = null;
    private var yearEnd = null;
    private var cachedMonth = null;
    private var monthStart = null;
    private var monthEnd = null;
    private var cachedDay = null;
    private var cachedSunriseInfo = null;
    private var cachedSunsetInfo = null;

    function initialize() {
        WatchFace.initialize();
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
            centerX = dc.getWidth() / 2;    
            centerY = dc.getHeight() / 2;
            dc.setPenWidth(PEN_WIDTH);
            dc.setAntiAlias(true); 
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Clear background
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // Get and show the current time
        var now = Time.now() as Time.Moment; 
        var nowInfo = Gregorian.info(now, Time.FORMAT_SHORT) as Gregorian.Info;

        if (cachedYear == null || cachedYear != nowInfo.year) {
            updateCachedYear(nowInfo.year);
        }
        if (cachedMonth == null || cachedMonth != nowInfo.month) {
            updateCachedMonth(nowInfo.year, nowInfo.month);
        }
        if (cachedDay == null || cachedDay != nowInfo.day) {
            updateCachedDay(nowInfo.day);
        }

        var yearProgress = now.subtract(yearStart).value().toFloat() / yearEnd.subtract(yearStart).value().toFloat();
        var monthProgress = now.subtract(monthStart).value().toFloat() / monthEnd.subtract(monthStart).value().toFloat();

        var clockTime = System.getClockTime();
        // clockTime.hour = 13;

        var halfDayProgress = (clockTime.hour % 12 * Gregorian.SECONDS_PER_HOUR + clockTime.min * Gregorian.SECONDS_PER_MINUTE + clockTime.sec).toFloat() / SECONDS_PER_HALF_DAY.toFloat();
        var isAM = clockTime.hour < 12;
        if (isAM) {
            if (cachedSunriseInfo != null) {
                var sunrise_progress = (cachedSunriseInfo.hour % 12 * Gregorian.SECONDS_PER_HOUR + cachedSunriseInfo.min * Gregorian.SECONDS_PER_MINUTE + cachedSunriseInfo.sec).toFloat() / SECONDS_PER_HALF_DAY.toFloat();
                drawProgressArc(dc, centerX, centerY, DIAMETERS[2], sunrise_progress, 1.0, Graphics.COLOR_DK_GRAY);
            } 
        } else {
            if (cachedSunsetInfo != null) {
                var sunsetProgress = (cachedSunsetInfo.hour % 12 * Gregorian.SECONDS_PER_HOUR + cachedSunsetInfo.min * Gregorian.SECONDS_PER_MINUTE + cachedSunsetInfo.sec).toFloat() / SECONDS_PER_HALF_DAY.toFloat();
                drawProgressArc(dc, centerX, centerY, DIAMETERS[2], 0, sunsetProgress, Graphics.COLOR_DK_GRAY);
            }
        }
        var hourProgress = (clockTime.min * Gregorian.SECONDS_PER_MINUTE + clockTime.sec).toFloat() / Gregorian.SECONDS_PER_HOUR.toFloat();

        drawProgressArc(dc, centerX, centerY, DIAMETERS[0], 0, yearProgress, Graphics.COLOR_RED);
        drawProgressArc(dc, centerX, centerY, DIAMETERS[1], 0, monthProgress, Graphics.COLOR_ORANGE);
        drawProgressArc(dc, centerX, centerY, DIAMETERS[2], 0, halfDayProgress, Graphics.COLOR_YELLOW);
        drawProgressArc(dc, centerX, centerY, DIAMETERS[3], 0, hourProgress, Graphics.COLOR_GREEN);

        
        if (!isSleep) {
            var minuteProgress = nowInfo.sec.toFloat() / Gregorian.SECONDS_PER_MINUTE.toFloat();
            drawProgressArc(dc, centerX, centerY, DIAMETERS[4], 0, minuteProgress, Graphics.COLOR_BLUE);
        }

    }

    function updateCachedYear(year) as Void {
        cachedYear = year;
        yearStart = Gregorian.moment({:year => year, :month => 1, :day => 1, :hour => 0, :min => 0, :sec => 0});
        yearEnd = Gregorian.moment({:year => year + 1, :month => 1, :day => 1, :hour => 0, :min => 0, :sec => 0});
    }

    function updateCachedMonth(year, month) as Void {
        cachedMonth = month;
        monthStart = Gregorian.moment({:year => year, :month => month, :day => 1, :hour => 0, :min => 0, :sec => 0});
        if (month == 12) {
            monthEnd = Gregorian.moment({:year => year + 1, :month => 1, :day => 1, :hour => 0, :min => 0, :sec => 0});
        } else {
            monthEnd = Gregorian.moment({:year => year, :month => month + 1, :day => 1, :hour => 0, :min => 0, :sec => 0});
        }
    }

    function updateCachedDay(day) as Void {
        cachedDay = day;

        //Get the last known location
        var posInfo = Position.getInfo();
        var myLocation = posInfo.accuracy != Position.QUALITY_NOT_AVAILABLE ? posInfo.position : null;

        // Fallback: If GPS is off, check the weather station's location
        if (myLocation == null) {
            try {
                var weatherIter = Weather.getCurrentConditions();
                if (weatherIter != null) {
                    myLocation = weatherIter.observationLocationPosition;
                }
            } catch(e) {
                // Ignore weather API failures and continue without sun times.
            }
        }

        // Get the sunrise moment
        if (myLocation != null) {
            try {
                var now = Time.now();
                var sunriseMoment = Weather.getSunrise(myLocation, now);
                var sunsetMoment = Weather.getSunset(myLocation, now);

                if (sunriseMoment != null && sunsetMoment != null) {
                    cachedSunriseInfo = Gregorian.info(sunriseMoment, Time.FORMAT_SHORT);
                    cachedSunsetInfo = Gregorian.info(sunsetMoment, Time.FORMAT_SHORT);
                }
            } catch(e) {
                // Ignore weather API failures and continue without sun times.
            }
        }
    }

    function drawProgressArc(dc, x, y, radius, start, end, color) {
        // 90 degrees is 12 o'clock in Garmin's coordinate system
        var startAngle = 90 - (start * 360);
        if (startAngle < 0) {
            startAngle += 360; // Ensure startAngle is positive
        }
        var endAngle = (90 - (end * 360));
        if (endAngle < 0) {
            endAngle += 360; // Ensure endAngle is positive
        }

        // Draw the arc
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, startAngle, endAngle);
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
    }

    // The user has just looked at their watch. Timers and animations may be started here.
    function onExitSleep() as Void {
        isSleep = false;
    }

    // Terminate any active timers and prepare for slow updates.
    function onEnterSleep() as Void {
        isSleep = true;
        WatchUi.requestUpdate(); 
    }

}
