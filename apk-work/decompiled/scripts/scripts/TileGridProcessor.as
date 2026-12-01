package
{
   import engine.MTileGrid;
   
   public class TileGridProcessor
   {
      
      public static const GROUND:int = 1;
      
      public var types:Array;
      
      private var grid:MTileGrid;
      
      public function TileGridProcessor()
      {
         super();
         types = new Array("ground");
      }
      
      public function imageToType(param1:int) : uint
      {
         if(param1 >= 0)
         {
            return 1;
         }
         return 0;
      }
      
      public function onTileEditCallback(param1:MTileGrid, param2:Number, param3:Number, param4:int) : void
      {
         grid = param1;
         processCell(param2,param3,param4);
         processCell(param2,param3 + 1);
         processCell(param2,param3 - 1);
         processCell(param2 - 1,param3);
         processCell(param2 + 1,param3);
      }
      
      private function processCell(param1:Number, param2:Number, param3:int = -3) : void
      {
         if(param3 == -3)
         {
            param3 = int(cellType(param1,param2));
         }
         var _loc4_:int = -1;
         if(param3)
         {
            _loc4_ = 0;
            if(!cellType(param1 + 1,param2))
            {
               _loc4_ += 1;
            }
            if(!cellType(param1,param2 - 1))
            {
               _loc4_ += 2;
            }
            if(!cellType(param1 - 1,param2))
            {
               _loc4_ += 4;
            }
            if(!cellType(param1,param2 + 1))
            {
               _loc4_ += 8;
            }
         }
         grid.setTile(param1,param2,_loc4_);
      }
      
      private function cellType(param1:Number, param2:Number) : uint
      {
         try
         {
            return imageToType(grid.getTile(param1,param2));
         }
         catch(e:Error)
         {
         }
         return 0;
      }
   }
}

