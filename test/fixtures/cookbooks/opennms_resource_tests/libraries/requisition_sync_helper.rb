# frozen_string_literal: true

require 'net/http'
require 'rexml/document'
require 'uri'

module OpennmsResourceTests
  module RequisitionSyncHelper
    # Poll the requisition REST endpoint until Provisiond completes the async
    # import triggered by `sync opennms_import <foreign_source>`.
    #
    # Because `model_import_sync` schedules its PUT as a delayed action at the
    # end of the Chef run, this wait block must also run as a delayed action so
    # it executes after the sync request is sent and before InSpec starts.
    def wait_for_requisition_sync(foreign_source, timeout: 60)
      ruby_block "wait for #{foreign_source} requisition sync" do
        block do
          uri = URI.parse("http://localhost:8980/opennms/rest/requisitions/#{URI.encode_uri_component(foreign_source)}")
          deadline = Time.now + timeout

          loop do
            begin
              req = Net::HTTP::Get.new(uri)
              req.basic_auth('admin', 'admin')
              res = Net::HTTP.start(uri.hostname, uri.port) { |http| http.request(req) }

              if res.code.to_i == 200
                doc = REXML::Document.new(res.body)
                el = doc.elements['/model-import']
                last_import = el&.attributes&.[]('last-import')
                date_stamp = el&.attributes&.[]('date-stamp')
                break if last_import && !last_import.empty? && (date_stamp.nil? || last_import >= date_stamp)
              end
            rescue StandardError
              # Keep polling if OpenNMS is still processing the requisition
            end

            raise "Timed out after #{timeout}s waiting for #{foreign_source} requisition sync" if Time.now >= deadline
            sleep 2
          end
        end
        action :nothing
        delayed_action :run
      end
    end
  end
end

Chef::Recipe.include(OpennmsResourceTests::RequisitionSyncHelper)
