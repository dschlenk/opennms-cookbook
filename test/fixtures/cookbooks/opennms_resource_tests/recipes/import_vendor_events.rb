node.override['opennms']['vendor_events']['files'] = ['Cisco.events.xml']
include_recipe 'opennms::import_vendor_events'

opennms_event 'uei.opennms.org/vendor/Cisco/traps/ciscoConfigManEvent' do
  source_name 'events/Cisco.events.xml'
  severity 'Warning'
  action :update
end
