import { WSBleMpDemoController } from './services/demo_controller.js';

App({
  globalData: {
    controller: null,
  },

  onLaunch() {
    this.globalData.controller = new WSBleMpDemoController({ userId: 'fitkeep_user' });
  },

  getController() {
    if (!this.globalData.controller) {
      this.globalData.controller = new WSBleMpDemoController({ userId: 'fitkeep_user' });
    }
    return this.globalData.controller;
  },
});
