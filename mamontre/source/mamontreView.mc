import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Table des segments des chiffres 0 à 9, dans l'ordre :
// a (haut), b (haut-droit), c (bas-droit), d (bas), e (bas-gauche),
// f (haut-gauche), g (milieu) — afficheur 7 segments années 1970.
const SEGMENTS = [
    [1, 1, 1, 1, 1, 1, 0], // 0
    [0, 1, 1, 0, 0, 0, 0], // 1
    [1, 1, 0, 1, 1, 0, 1], // 2
    [1, 1, 1, 1, 0, 0, 1], // 3
    [0, 1, 1, 0, 0, 1, 1], // 4
    [1, 0, 1, 1, 0, 1, 1], // 5
    [1, 0, 1, 1, 1, 1, 1], // 6
    [1, 1, 1, 0, 0, 0, 0], // 7
    [1, 1, 1, 1, 1, 1, 1], // 8
    [1, 1, 1, 1, 0, 1, 1], // 9
];

class mamontreView extends WatchUi.WatchFace {

    function initialize() {
        WatchFace.initialize();
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.WatchFace(dc));
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view : dessine l'heure en chiffres 7 segments,
    // à la plus grande taille possible pour l'écran rond.
    function onUpdate(dc as Dc) as Void {
        View.onUpdate(dc);

        var clockTime = System.getClockTime();
        var chiffres = [
            (clockTime.hour / 10).toNumber(), clockTime.hour % 10,
            (clockTime.min / 10).toNumber(), clockTime.min % 10
        ];

        // Fond noir, chiffres rouges.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);

        // Géométrie maximale : quatre chiffres et les deux points
        // tiennent dans 92 % de la largeur ; la hauteur des chiffres
        // découle des proportions classiques (hauteur = largeur / 0,55).
        var largeur = dc.getWidth();
        var hauteur = dc.getHeight();
        var ep = hauteur * 0.045;             // épaisseur des segments
        var lw = largeur * 0.163;             // largeur d'un chiffre
        var lh = lw / 0.55;                   // hauteur d'un chiffre
        var esp = ep;                         // espacement entre éléments
        var total = 4 * lw + 5 * esp;         // disposition : D D : D D
        var maxL = largeur * 0.92;
        if (total > maxL) {
            var k = maxL / total;
            ep *= k; lw *= k; lh *= k; esp *= k;
        }
        var x = (largeur - total) / 2;
        var y = (hauteur - lh) / 2;

        for (var i = 0; i < 4; i++) {
            _dessinerChiffre(dc, x, y, lw, lh, ep, chiffres[i]);
            x += lw + esp;
            if (i == 1) {
                // Les deux points clignotent au rythme des secondes :
                // affichés une seconde sur deux (seconde paire → visibles).
                if (clockTime.sec % 2 == 0) {
                    _dessinerPoints(dc, x + esp / 2, y, lh, ep);
                }
                x += esp;
            }
        }
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
    }

    // The user has just looked at their watch. Timers and animations may be started here.
    function onExitSleep() as Void {
    }

    // Terminate any active timers and prepare for slow updates.
    function onEnterSleep() as Void {
    }

    // Dessine un chiffre 7 segments dont le coin haut-gauche est (x, y).
    private function _dessinerChiffre(dc as Dc, x as Lang.Numeric, y as Lang.Numeric, l as Lang.Numeric, h as Lang.Numeric, ep as Lang.Numeric, n as Lang.Numeric) as Void {
        var seg = SEGMENTS[n];
        var demi = ep / 2;
        var ecart = ep / 4;                   // petit intervalle entre segments
        var xcGauche = x + demi;
        var xcDroit = x + l - demi;

        if (seg[0] == 1) { _segmentHorizontal(dc, x + l / 2, y + demi, l - 2 * ecart, ep); }
        if (seg[1] == 1) { _segmentVertical(dc, xcDroit, y + h * 0.25, h / 2 - ecart, ep); }
        if (seg[2] == 1) { _segmentVertical(dc, xcDroit, y + h * 0.75, h / 2 - ecart, ep); }
        if (seg[3] == 1) { _segmentHorizontal(dc, x + l / 2, y + h - demi, l - 2 * ecart, ep); }
        if (seg[4] == 1) { _segmentVertical(dc, xcGauche, y + h * 0.75, h / 2 - ecart, ep); }
        if (seg[5] == 1) { _segmentVertical(dc, xcGauche, y + h * 0.25, h / 2 - ecart, ep); }
        if (seg[6] == 1) { _segmentHorizontal(dc, x + l / 2, y + h / 2, l - 2 * ecart, ep); }
    }

    // Segment horizontal centré en (xc, yc), bout à bout sur « longueur ».
    // Hexagone à extrémités biseautées, comme les vrais afficheurs 7 segments.
    private function _segmentHorizontal(dc as Dc, xc as Lang.Numeric, yc as Lang.Numeric, longueur as Lang.Numeric, ep as Lang.Numeric) as Void {
        var demi = ep / 2;
        var x0 = xc - longueur / 2;
        var x1 = xc + longueur / 2;
        dc.fillPolygon([
            [x0, yc],
            [x0 + demi, yc - demi],
            [x1 - demi, yc - demi],
            [x1, yc],
            [x1 - demi, yc + demi],
            [x0 + demi, yc + demi]
        ]);
    }

    // Segment vertical centré en (xc, yc), bout à bout sur « longueur ».
    private function _segmentVertical(dc as Dc, xc as Lang.Numeric, yc as Lang.Numeric, longueur as Lang.Numeric, ep as Lang.Numeric) as Void {
        var demi = ep / 2;
        var y0 = yc - longueur / 2;
        var y1 = yc + longueur / 2;
        dc.fillPolygon([
            [xc, y0],
            [xc + demi, y0 + demi],
            [xc + demi, y1 - demi],
            [xc, y1],
            [xc - demi, y1 - demi],
            [xc - demi, y0 + demi]
        ]);
    }

    // Les deux points des deux-points, en carrés (style afficheur).
    private function _dessinerPoints(dc as Dc, xc as Lang.Numeric, y as Lang.Numeric, h as Lang.Numeric, ep as Lang.Numeric) as Void {
        var r = ep * 0.35;
        dc.fillRectangle(xc - r, y + h / 3 - r, 2 * r, 2 * r);
        dc.fillRectangle(xc - r, y + 2 * h / 3 - r, 2 * r, 2 * r);
    }

}