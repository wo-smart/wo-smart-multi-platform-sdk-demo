import { WSBleMpDemoController } from './services/demo_controller.js';

App({
  globalData: {
    controller: null,
  },

  onLaunch() {
    this.globalData.controller = new WSBleMpDemoController({ userId: 'mp_demo_user' });
  },

  getController() {
    if (!this.globalData.controller) {
      this.globalData.controller = new WSBleMpDemoController({ userId: 'mp_demo_user' });
    }
    return this.globalData.controller;
  },
});
