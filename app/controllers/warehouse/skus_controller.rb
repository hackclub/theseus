class Warehouse::SKUsController < ApplicationController
  before_action :set_warehouse_sku, only: %i[ show edit update ]

  # GET /warehouse/skus or /warehouse/skus.json
  def index
    authorize Warehouse::SKU
    include_non_inventory = params[:include_non_inventory].present?
    warehouse_skus = include_non_inventory ? Warehouse::SKU.all : Warehouse::SKU.in_inventory
    view = params[:view] == "flat" ? "flat" : "grouped"
    render Views::Warehouse::SKUs::Index.new(warehouse_skus:, include_non_inventory:, view:)
  end

  # GET /warehouse/skus/1 or /warehouse/skus/1.json
  def show
    authorize @warehouse_sku
    @recent_orders = Warehouse::Order.joins(:line_items)
      .where(warehouse_line_items: { sku_id: @warehouse_sku.id })
      .distinct.order(created_at: :desc).limit(10)
    outstanding_pos = Warehouse::PurchaseOrder.joins(:line_items)
      .where(warehouse_purchase_order_line_items: { sku_id: @warehouse_sku.id })
      .where.not(status: "completed")
      .distinct
    completed_pos = Warehouse::PurchaseOrder.joins(:line_items)
      .where(warehouse_purchase_order_line_items: { sku_id: @warehouse_sku.id })
      .where(status: "completed")
      .distinct.order(created_at: :desc).limit(10)
    @recent_purchase_orders = (outstanding_pos + completed_pos).sort_by(&:created_at).reverse
  end

  # GET /warehouse/skus/1/edit
  def edit
    authorize @warehouse_sku
  end

  # PATCH/PUT /warehouse/skus/1 or /warehouse/skus/1.json
  def update
    authorize @warehouse_sku
    respond_to do |format|
      if @warehouse_sku.update(warehouse_sku_params)
        format.html { redirect_to @warehouse_sku, notice: "WarehouseSKU was successfully updated." }
        format.json { render :show, status: :ok, location: @warehouse_sku }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @warehouse_sku.errors, status: :unprocessable_entity }
      end
    end
  end

  # GET /warehouse/skus/import
  def import
    authorize Warehouse::SKU, :import_from_zenventory?
    @query = params[:q].to_s.strip
    @results = []
    @already_imported = []
    @local_skus = {}

    if @query.present?
      items = Zenventory.get_items(searchFor: @query)
      @local_skus = Warehouse::SKU.where(sku: items.map { |i| i[:sku] }).index_by(&:sku)

      items.each do |item|
        if @local_skus[item[:sku]]
          @already_imported << item
        else
          @results << item
        end
      end
    end
  end

  # POST /warehouse/skus/import
  def import_create
    authorize Warehouse::SKU, :import_from_zenventory?

    item = Zenventory.get_item(params[:zenventory_id])
    sku_code = item[:sku]

    if Warehouse::SKU.exists?(sku: sku_code)
      redirect_to import_warehouse_skus_path(q: sku_code), alert: "#{sku_code} already exists in Theseus."
      return
    end

    name = item[:description].presence || sku_code
    warehouse_sku = Warehouse::SKU.create!(
      sku: sku_code,
      name: name,
      description: item[:description],
      category: Warehouse::SKU.guess_category(name, sku_code),
      zenventory_id: item[:id].to_s,
      average_po_cost: item[:unitCost]&.zero? ? nil : item[:unitCost],
      country_of_origin: item[:userField1],
      hs_code: item[:userField2],
      enabled: true
    )

    redirect_to warehouse_sku, notice: "Imported #{sku_code} from Zenventory."
  end


  private
    # Use callbacks to share common setup or constraints between actions.
    def set_warehouse_sku
      @warehouse_sku = Warehouse::SKU.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def warehouse_sku_params
      params.expect(warehouse_sku: [
        :sku, :name, :description, :customs_description,
        :in_stock, :ai_enabled, :enabled, :category, :country_of_origin,
        :hs_code, :average_po_cost, :declared_unit_cost_override,
        :inbound, :zenventory_id
      ])
    end
end
