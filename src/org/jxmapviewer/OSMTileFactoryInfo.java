package org.jxmapviewer;

import org.jxmapviewer.viewer.TileFactoryInfo;

/**
 * Overrides jxmapviewer2-2.0's OSMTileFactoryInfo (which hardcoded http://tile.openstreetmap.org in 2015)
 * to use https:// directly, since Java's HttpURLConnection refuses cross-protocol HTTP->HTTPS redirects.
 */
public class OSMTileFactoryInfo extends TileFactoryInfo {

	private static final int max = 19;

	public OSMTileFactoryInfo() {
		super(
			"OpenStreetMap",
			1,
			max - 2,
			max,
			256,
			true,
			true,
			"https://tile.openstreetmap.org",
			"x",
			"y",
			"z"
		);
	}

	@Override
	public String getTileUrl(int x, int y, int zoom) {
		zoom = max - zoom;
		return this.baseURL + "/" + zoom + "/" + x + "/" + y + ".png";
	}
}
