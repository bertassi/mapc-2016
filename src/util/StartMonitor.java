package util;

import java.awt.BorderLayout;
import java.awt.Color;
import java.awt.Component;
import java.awt.Container;
import java.awt.Font;
import java.lang.reflect.Method;
import java.rmi.NotBoundException;
import java.rmi.RemoteException;
import javax.swing.Box;
import javax.swing.JButton;
import javax.swing.JFrame;
import javax.swing.JPanel;
import javax.swing.SwingUtilities;
import org.w3c.dom.Document;

import massim.competition2015.monitor.GraphMonitor;
import massim.test.InvalidConfigurationException;

public class StartMonitor {

	public static void main(String[] args) throws InvalidConfigurationException {
		String[] monitorArgs = (args != null && args.length > 0)
			? args
			: new String[] { "-rmihost", "localhost", "-rmiport", "1099" };

		ThrottledGraphMonitor monitor = new ThrottledGraphMonitor(monitorArgs);
		SwingUtilities.invokeLater(() -> attachButton(monitor));
		monitor.startLoop();
	}

	/**
	 * Fixes two 2016 GraphMonitor performance bugs without touching the original JAR:
	 * 1) runMonitor() polled getRMIObject() in an unthrottled while(true) loop (100% CPU, starving MASSim server RMI);
	 * 2) run() called xmlWriteSync.wait() outside synchronized(xmlWriteSync), throwing IllegalMonitorStateException
	 *    and sleeping 500ms on every unchanged frame.
	 */
	private static class ThrottledGraphMonitor extends GraphMonitor {
		private static final long serialVersionUID = 1L;
		private long lastPollMs = 0L;

		ThrottledGraphMonitor(String[] args) {
			super(args);
		}

		@Override
		protected Document getRMIObject(String host, int port, String service)
				throws RemoteException, NotBoundException {
			long elapsed = System.currentTimeMillis() - lastPollMs;
			if (elapsed < 180L) {
				try {
					Thread.sleep(180L - elapsed);
				} catch (InterruptedException e) {
					Thread.currentThread().interrupt();
				}
			}
			lastPollMs = System.currentTimeMillis();
			return super.getRMIObject(host, port, service);
		}

		void startLoop() {
			try {
				Method m = GraphMonitor.class.getDeclaredMethod("runMonitor");
				m.setAccessible(true);
				m.invoke(this);
			} catch (Exception e) {
				throw new RuntimeException("Falha ao iniciar GraphMonitor", e);
			}
		}
	}

	private static void attachButton(JFrame frame) {
		frame.setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
		Container content = frame.getContentPane();
		JPanel menuBar = findNorthMenuPanel(content);
		if (menuBar == null) {
			return;
		}
		JButton stopBtn = new JButton("Encerrar e Limpar");
		stopBtn.setBackground(new Color(220, 38, 38));
		stopBtn.setForeground(Color.WHITE);
		stopBtn.setOpaque(true);
		stopBtn.setBorderPainted(false);
		stopBtn.setFocusPainted(false);
		stopBtn.setFont(stopBtn.getFont().deriveFont(Font.BOLD));
		stopBtn.addActionListener(e -> System.exit(0));

		menuBar.add(Box.createHorizontalStrut(12));
		menuBar.add(stopBtn);
		menuBar.revalidate();
		menuBar.repaint();
	}

	private static JPanel findNorthMenuPanel(Container root) {
		for (Component c : root.getComponents()) {
			if (c instanceof JPanel) {
				JPanel p = (JPanel) c;
				if (p.getLayout() instanceof BorderLayout) {
					Component north = ((BorderLayout) p.getLayout()).getLayoutComponent(BorderLayout.NORTH);
					if (north instanceof JPanel) {
						return (JPanel) north;
					}
				}
			}
		}
		return null;
	}
}
