require 'rexml/document'

class ScriptdScript < Inspec.resource(1)
  name 'scriptd_script'

  desc '
    Custom InSpec resource to validate OpenNMS scriptd scripts in config file
  '

  example '
    describe scriptd_script("beanshell", "event", "log = bsf.lookupBean(\"log\")", ["uei.opennms.org/anUei"]) do
      it { should exist }
    end
  '

  attr_reader :type, :uei, :script

  def initialize(language, type, script, ueis = nil)
    @exists = false
    @type = type
    @script = nil
    @uei = ueis.is_a?(String) ? [ueis] : ueis

    doc = REXML::Document.new(inspec.file('/opt/opennms/etc/scriptd-configuration.xml').content)
    xpath = "/scriptd-configuration/#{type}-script[@language = '#{language}']"

    unless doc.root.elements[xpath].nil?
      doc.root.elements.each(xpath) do |script_el|
        @script = ''
        script_el.texts.each do |t|
          @script += t.value
        end
        @script = @script.strip
        next unless @script == script.strip

        if type == 'event' && @uei
          ul = []
          script_el.each_element('uei') do |u|
            ul << u.attributes['name']
          end
          @exists = ul.sort == @uei.sort
        else
          @exists = true
        end
      end
    end
  end

  def exist?
    @exists
  end
end
