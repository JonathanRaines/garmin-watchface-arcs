import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;
import Toybox.Time.Gregorian;
import Toybox.Time;

class ArcsView extends WatchUi.WatchFace {
    
    private const diameters = [115, 100, 85, 70, 55]; 
    private const penWidth = 10;
    private var isSleep = true; 

    function initialize() {
        WatchFace.initialize();

    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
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
        var now_info = Gregorian.info(now, Time.FORMAT_SHORT) as Gregorian.Info;
        var year_start = Gregorian.moment({:year => now_info.year, :month => 1, :day => 1, :hour => 0, :min => 0, :sec => 0});
        var year_end = Gregorian.moment({:year => now_info.year + 1, :month => 1, :day => 1, :hour => 0, :min => 0, :sec => 0});
        var year_progress = now.subtract(year_start).value().toFloat() / year_end.subtract(year_start).value().toFloat();
        var month_start = Gregorian.moment({:year => now_info.year, :month => now_info.month, :day => 1, :hour => 0, :min => 0, :sec => 0});
        var month_end = Gregorian.moment({:year => now_info.year, :month => now_info.month + 1, :day => 1, :hour => 0, :min => 0, :sec => 0});
        var month_progress = now.subtract(month_start).value().toFloat() / month_end.subtract(month_start).value().toFloat();
        var clockTime = System.getClockTime();
        var day_progress = 2 * (clockTime.hour * Gregorian.SECONDS_PER_HOUR + clockTime.min * Gregorian.SECONDS_PER_MINUTE + clockTime.sec).toFloat() / Gregorian.SECONDS_PER_DAY.toFloat();
        if (day_progress >= 1.0) {
            day_progress -= 1.0; // TODO: quick fix for 12 h hour hand.
        }
        var hour_progress = (clockTime.min * Gregorian.SECONDS_PER_MINUTE + clockTime.sec).toFloat() / Gregorian.SECONDS_PER_HOUR.toFloat();

        var centerX = dc.getWidth() / 2;    
        var centerY = dc.getHeight() / 2;
        dc.setPenWidth(penWidth);
        dc.setAntiAlias(true); 


        drawProgressArc(dc, centerX, centerY, diameters[0], year_progress, Graphics.COLOR_RED);
        drawProgressArc(dc, centerX, centerY, diameters[1], month_progress, Graphics.COLOR_ORANGE);
        drawProgressArc(dc, centerX, centerY, diameters[2], day_progress, Graphics.COLOR_YELLOW);
        drawProgressArc(dc, centerX, centerY, diameters[3], hour_progress, Graphics.COLOR_GREEN);
        
        if (!isSleep) {
            var minute_progress = now_info.sec.toFloat() / Gregorian.SECONDS_PER_MINUTE.toFloat();
            drawProgressArc(dc, centerX, centerY, diameters[4], minute_progress, Graphics.COLOR_BLUE);
        }

    }

    function drawProgressArc(dc, x, y, radius, progress, color) {
        if (progress < 0) { return; }
        
        // 90 degrees is 12 o'clock in Garmin's coordinate system
        var startAngle = 90;
        var endAngle = (90 - (progress * 360));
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
