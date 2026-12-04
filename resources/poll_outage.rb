include Opennms::XmlHelper
include Opennms::Cookbook::PollOutageTemplate

unified_mode true

property :outage_name, String, name_property: true
# "id" => { "day" => "(monday|tuesday|wednesday|thursday|friday|saturday|sunday|[1-3][0-9]|[1-9])", "begins" => "dd-MMM-yyyy HH:mm:ss", "ends" => "HH:mm:ss" }
property :times, Array, callbacks:  {
  'should be an Array of Hashes with string keys `begins` and `ends` with string values in the format `dd-MMM-yyyy HH:mm:ss` or `HH:mm:ss` and optional string keys `day` with value matching pattern `(monday|tuesday|wednesday|thursday|friday|saturday|sunday|[1-3][0-9]|[1-9])` and `id` with string value' => lambda do |p|
    dtregex = /\A(?:\d{2}-[A-Z][a-z]{2}-\d{4} )?\d{2}:\d{2}:\d{2}\z/
    !p.any? do |a|
      !a.is_a?(Hash) &&
        !a.any? do |k, v|
          !k.is_a?(String) ||
            !v.is_a?(Hash) ||
            !v['begins'].nil? ||
            !v['ends'].nil? ||
            !v['begins'].match?(dtregex) ||
            !v['ends'].match?(dtregex) ||
            !time_str?(v['begins']) ||
            !time_str?(v['ends']) ||
            (v['day'].nil? ? false : !day_str?(v['day'])) ||
            (v['id'].nili? ? false : !v['id'].is_a?(String))
        end
    end
  end,
}
property :type, String, equal_to: %w(specific daily weekly monthly)
property :interfaces, Array, callbacks: {
  'array of strings representing IP addresses' => lambda do |p|
    !p.any? do |a|
      !a.is_a?(String) || (!a.eql?('match-any') && !begin
       IPAddr.new(a)
       true
                                                    rescue
                                                      false
     end)
    end
  end,
}
property :nodes, Array, callbacks: {
  'array of integers representing node IDs' => lambda do |p|
    !p.any? { |a| !a.is_a?(Integer) }
  end,
}

action_class do
  include Opennms::Cookbook::PollOutageTemplate

  def day_str?(str)
    return false unless str.is_a?(String)
    str.match?(/(monday|tuesday|wednesday|thursday|friday|saturday|sunday|[1-3][0-9]|[1-9])/)
  end

  def time_str?(str)
    begin
      return false unless str.is_a?(String)

      # Enforce exact format structure using \A and \z anchors
      pattern = /\A(?:\d{2}-[A-Z][a-z]{2}-\d{4} )?\d{2}:\d{2}:\d{2}\z/
      return false unless str.match?(pattern)

      # Verify the calendar date and 24-hour time are logically valid
      format = str.include?('-') ? '%d-%b-%Y %H:%M:%S' : '%H:%M:%S'
      DateTime.strptime(str, format)
      true
    rescue Date::Error
      false
    end
  end
end

load_current_value do |new_resource|
  r = poll_outage_resource
  if r.nil?
    ro_poll_outage_resource_init
    r = ro_poll_outage_resource
  end
  poll_outage = r.variables[:poll_outages][new_resource.outage_name]
  current_value_does_not_exist! if poll_outage.nil?
  type new_resource.type unless new_resource.type.nil?
  %i(times interfaces nodes).each do |p|
    send(p, poll_outage[p])
  end
end

action :create do
  converge_if_changed do
    poll_outage_resource_init
    poll_outage = poll_outage_resource.variables[:poll_outages][new_resource.outage_name]
    if poll_outage.nil?
      raise Chef::Exceptions::ValidationFailed, 'Property `times` is required for action :create' if new_resource.times.nil?
      raise Chef::Exceptions::ValidationFailed, 'Property `type` is required for action :create' if new_resource.type.nil?
      poll_outage_resource.variables[:poll_outages][new_resource.outage_name] = {
        times: new_resource.times,
        type: new_resource.type || 'specific',
        interfaces: new_resource.interfaces,
        nodes: new_resource.nodes,
      }
    else
      run_action(:update)
    end
  end
end

action :create_if_missing do
  poll_outage_resource_init
  poll_outage = poll_outage_resource.variables[:poll_outages][new_resource.outage_name]
  run_action(:create) if poll_outage.nil?
end

action :update do
  converge_if_changed(:times, :type, :interfaces, :nodes) do
    poll_outage_resource_init
    poll_outage = poll_outage_resource.variables[:poll_outages][new_resource.outage_name]
    raise Chef::Exceptions::CurrentValueDoesNotExist if poll_outage.nil?
    poll_outage[:times] = new_resource.times unless new_resource.times.nil?
    poll_outage[:type] = new_resource.type unless new_resource.type.nil?
    poll_outage[:interfaces] = new_resource.interfaces unless new_resource.interfaces.nil?
    poll_outage[:nodes] = new_resource.nodes unless new_resource.nodes.nil?
  end
end

action :delete do
  poll_outage_resource_init
  poll_outage = poll_outage_resource.variables[:poll_outages][new_resource.outage_name]
  converge_by("Removing scheduled outage #{new_resource.outage_name}") do
    poll_outage_resource.variables[:poll_outages].delete(new_resource.outage_name)
  end unless poll_outage.nil?
end
