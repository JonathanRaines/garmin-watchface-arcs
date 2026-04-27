import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;
import Toybox.Time.Gregorian;
import Toybox.Time;
import Toybox.Position;
import Toybox.Weather;

class ArcsView extends WatchUi.WatchFace {
    
    private const ARC_WIDTHS = [10, 10, 20, 10, 10];
    private const SUNLIGHT_WIDTH = 10;
    private const GAP = 5;
    private const SECONDS_PER_HALF_DAY = Gregorian.SECONDS_PER_DAY / 2;
    private const DARKER_YELLOW = 0x333300;
    private var centerX = null;
    private var centerY = null;
    private var diameters as Array<Number> =  new Array<Number>[5]; // Must match the size of ARC_WIDTHS
    private var isSleep = false;    
    private var cachedYear = null;
    private var yearStart = null;
    private var yearEnd = null;
    private var cachedMonth = null;
    private var monthStart = null;
    private var monthEnd = null;
    private var cachedDay = null;
    private var cachedSunriseInfo = Gregorian.info(Gregorian.moment({:hour => 6, :min => 0, :sec => 0}), Time.FORMAT_SHORT); // Default sunrise time
    private var cachedSunsetInfo = Gregorian.info(Gregorian.moment({:hour => 18, :min => 0, :sec => 0}), Time.FORMAT_SHORT); // Default sunset time

    function initialize() {
        WatchFace.initialize();
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
            centerX = dc.getWidth() / 2;    
            centerY = dc.getHeight() / 2;
            diameters = setDiameters(centerX, ARC_WIDTHS, GAP);
            dc.setAntiAlias(true); 
    }

    function setDiameters(screenHalfWidth as Number, widths as Array<Number>, gap as Number) as Array<Number> {
        var _diameters = new Array<Number>[widths.size()];
        _diameters[0] = screenHalfWidth - gap - widths[0] / 2;
        for (var i = 1; i < widths.size(); i++) {
            _diameters[i] = _diameters[i - 1] - (widths[i] + widths[i - 1]) / 2 - gap;
        }
        return _diameters;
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
                drawProgressArc(dc, centerX, centerY, diameters[2], SUNLIGHT_WIDTH, 0, sunrise_progress, DARKER_YELLOW);
            } 
        } else {
            if (cachedSunsetInfo != null) {
                var sunsetProgress = (cachedSunsetInfo.hour % 12 * Gregorian.SECONDS_PER_HOUR + cachedSunsetInfo.min * Gregorian.SECONDS_PER_MINUTE + cachedSunsetInfo.sec).toFloat() / SECONDS_PER_HALF_DAY.toFloat();
                drawProgressArc(dc, centerX, centerY, diameters[2], SUNLIGHT_WIDTH, 0, sunsetProgress, DARKER_YELLOW);
            }
        }
        var hourProgress = (clockTime.min * Gregorian.SECONDS_PER_MINUTE + clockTime.sec).toFloat() / Gregorian.SECONDS_PER_HOUR.toFloat();

        drawProgressArc(dc, centerX, centerY, diameters[0], ARC_WIDTHS[0], 0, yearProgress, Graphics.COLOR_RED);
        drawProgressArc(dc, centerX, centerY, diameters[1], ARC_WIDTHS[1], 0, monthProgress, Graphics.COLOR_ORANGE);
        drawProgressArc(dc, centerX, centerY, diameters[2], ARC_WIDTHS[2], 0, halfDayProgress, Graphics.COLOR_YELLOW);
        drawProgressArc(dc, centerX, centerY, diameters[3], ARC_WIDTHS[3], 0, hourProgress, Graphics.COLOR_GREEN);

        
        if (!isSleep) {
            var minuteProgress = nowInfo.sec.toFloat() / Gregorian.SECONDS_PER_MINUTE.toFloat();
            drawProgressArc(dc, centerX, centerY, diameters[4], ARC_WIDTHS[4], 0, minuteProgress, Graphics.COLOR_BLUE);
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

    function drawProgressArc(dc, x, y, radius, width, start, end, color) {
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
        dc.setPenWidth(width);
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
